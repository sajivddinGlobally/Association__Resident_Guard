import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';

/// MMC - Association billing (16 Dec 2026), RESIDENT side.
/// Paisa seedha society Association ke bank / UPI mein jaata hai. Resident "I have paid" karke
/// UTR, amount, date, method bhejta hai -> Association website par verify karti hai -> receipt.
///
/// APIs: /api/v1/resident/mmc/bills, /bills/{id}, /bills/{id}/submit, /submissions/{id}, /receipts, /popup
const String kMmcApiBase = 'https://admin.ascentpms.care/api/v1';

class MmcApiException implements Exception {
  final String message;
  final Map<String, dynamic> fieldErrors;
  MmcApiException(this.message, [this.fieldErrors = const {}]);
  @override
  String toString() => message;
}

class MmcPayApi {
  MmcPayApi._();
  static final MmcPayApi instance = MmcPayApi._();

  // Alag Dio: login token wahi (Hive), app ka global error snackbar nahi - message screen par hi
  late final Dio _dio = _build();

  Dio _build() {
    final dio = Dio(
      BaseOptions(
        baseUrl: kMmcApiBase,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 40),
        sendTimeout: const Duration(seconds: 20),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final box = Hive.isBoxOpen("associationdata")
              ? Hive.box("associationdata")
              : await Hive.openBox("associationdata");
          final token = box.get("token");
          if (token != null && token.toString().isNotEmpty) {
            options.headers["Authorization"] = "Bearer $token";
          }
          handler.next(options);
        },
      ),
    );
    return dio;
  }

  Map<String, dynamic> _data(Response res) {
    final body = res.data;
    if (body is Map) {
      if (body['status'] == false) {
        throw MmcApiException(
          mmcStr(body['message'], 'Something went wrong. Please try again.'),
        );
      }
      final d = body['data'];
      if (d is Map) return Map<String, dynamic>.from(d);
      return Map<String, dynamic>.from(body);
    }
    throw MmcApiException('Unexpected response from server.');
  }

  MmcApiException _err(Object e) {
    if (e is MmcApiException) return e;
    if (e is DioException) {
      final body = e.response?.data;
      if (body is Map) {
        final errs = body['errors'] is Map
            ? Map<String, dynamic>.from(body['errors'])
            : <String, dynamic>{};
        return MmcApiException(
          mmcStr(body['message'], 'Something went wrong. Please try again.'),
          errs,
        );
      }
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return MmcApiException(
          'No internet connection. Please check and try again.',
        );
      }
    }
    return MmcApiException('Something went wrong. Please try again.');
  }

  Future<Map<String, dynamic>> _get(String path) async {
    try {
      return _data(await _dio.get(path));
    } catch (e) {
      throw _err(e);
    }
  }

  Future<Map<String, dynamic>> bills() => _get('/resident/mmc/bills');
  Future<Map<String, dynamic>> bill(int id) => _get('/resident/mmc/bills/$id');
  Future<Map<String, dynamic>> submission(int id) =>
      _get('/resident/mmc/submissions/$id');
  Future<Map<String, dynamic>> receipts() => _get('/resident/mmc/receipts');
  Future<Map<String, dynamic>> popup() => _get('/resident/mmc/popup');

  /// Association app (sirf dekhna): GET /committee/mmc/... (wahi login token)
  Future<Map<String, dynamic>> committee(
    String path, [
    Map<String, dynamic>? query,
  ]) async {
    try {
      return _data(
        await _dio.get('/committee/mmc$path', queryParameters: query),
      );
    } catch (e) {
      throw _err(e);
    }
  }

  /// Association app: koi bhi GET (jaise /committee/charges/collection) - wahi token
  Future<Map<String, dynamic>> getPath(
    String path, [
    Map<String, dynamic>? query,
  ]) async {
    try {
      return _data(await _dio.get(path, queryParameters: query));
    } catch (e) {
      throw _err(e);
    }
  }

  /// QR image ke bytes (public file - token nahi chahiye)
  Future<List<int>> downloadBytes(String url) async {
    try {
      final res = await Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 40),
        ),
      ).get<List<int>>(url, options: Options(responseType: ResponseType.bytes));
      final data = res.data;
      if (data == null || data.isEmpty) {
        throw MmcApiException('QR could not be downloaded.');
      }
      return data;
    } catch (e) {
      if (e is MmcApiException) rethrow;
      throw MmcApiException(
        'QR could not be downloaded. Please check your internet.',
      );
    }
  }

  /// Returns {message, submission}
  Future<Map<String, dynamic>> submit(
    int billId, {
    required String utr,
    required num amount,
    required String paymentDate,
    required String paymentMethod,
  }) async {
    try {
      final res = await _dio.post(
        '/resident/mmc/bills/$billId/submit',
        data: {
          // UTR (naya field) + transaction_id (purane server ke liye same value)
          'utr': utr,
          'transaction_id': utr,
          'amount': amount,
          'payment_date': paymentDate,
          'payment_method': paymentMethod,
        },
      );
      final body = res.data;
      final d = _data(res);
      return {
        'message': body is Map ? mmcStr(body['message']) : '',
        'submission': mmcMap(d['submission']),
      };
    } catch (e) {
      throw _err(e);
    }
  }
}

// ---------------------------------------------------------------------------
// JSON helpers (server kabhi number string mein bhejta hai)
// ---------------------------------------------------------------------------
String mmcStr(dynamic v, [String fallback = '']) {
  if (v == null) return fallback;
  final s = v.toString();
  return s.isEmpty || s == 'null' ? fallback : s;
}

num mmcNum(dynamic v) {
  if (v is num) return v;
  return num.tryParse(mmcStr(v)) ?? 0;
}

int? mmcInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(mmcStr(v));
}

bool mmcBool(dynamic v) => v == true || v == 1 || v == '1' || v == 'true';

Map<String, dynamic> mmcMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> mmcList(dynamic v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : <Map<String, dynamic>>[];

// ---------------------------------------------------------------------------
// UI helpers (app ke rang: dark #101C16, cream #FFFCEB, gold #C59A3F)
// ---------------------------------------------------------------------------
class MmcUi {
  static const dark = Color(0xFF101C16);
  static const cream = Color(0xFFFFFCEB);
  static const card = Color(0xFFFFFFFF);
  static const gold = Color(0xFFC59A3F);
  static const border = Color(0xFFE6E1CF);
  static const muted = Color(0xFF6B7280);
  static const green = Color(0xFF15803D);
  static const greenBg = Color(0xFFDCFCE7);
  static const amber = Color(0xFF92400E);
  static const amberBg = Color(0xFFFEF3C7);
  static const red = Color(0xFFB91C1C);
  static const redBg = Color(0xFFFEE2E2);

  static TextStyle t(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = dark,
    double? height,
  }) => GoogleFonts.outfit(
    fontSize: size.sp,
    fontWeight: weight,
    color: color,
    height: height,
  );

  /// display_status -> (text color, background)
  static (Color, Color) statusColors(String key) {
    switch (key) {
      case 'paid':
      case 'approved':
        return (green, greenBg);
      case 'overdue':
      case 'rejected':
        return (red, redBg);
      case 'defaulter':
        return (Colors.white, red);
      case 'partial':
        return (const Color(0xFF9A3412), const Color(0xFFFFEDD5));
      default:
        return (amber, amberBg); // outstanding / under_verification / submitted
    }
  }
}

class MmcStatusChip extends StatelessWidget {
  final String statusKey;
  final String label;
  const MmcStatusChip({
    super.key,
    required this.statusKey,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = MmcUi.statusColors(statusKey);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        label,
        style: MmcUi.t(12, weight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class MmcCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Color? borderColor;
  const MmcCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: color ?? MmcUi.card,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: borderColor ?? MmcUi.border),
      ),
      child: child,
    );
  }
}

class MmcKv extends StatelessWidget {
  final String k;
  final String v;
  final bool strong;
  final Widget? trailing;
  const MmcKv(this.k, this.v, {super.key, this.strong = false, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 7.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(k, style: MmcUi.t(13, color: MmcUi.muted)),
          ),
          SizedBox(width: 10.w),
          Expanded(
            flex: 6,
            child: Text(
              v.isEmpty ? '—' : v,
              textAlign: TextAlign.right,
              style: MmcUi.t(
                14,
                weight: strong ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
          if (trailing != null) ...[SizedBox(width: 6.w), trailing!],
        ],
      ),
    );
  }
}

class MmcPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool outlined;
  const MmcPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? SizedBox(
            width: 20.w,
            height: 20.w,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: outlined ? MmcUi.dark : Colors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18.sp,
                  color: outlined ? MmcUi.dark : Colors.white,
                ),
                SizedBox(width: 8.w),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: MmcUi.t(
                    15,
                    weight: FontWeight.w600,
                    color: outlined ? MmcUi.dark : Colors.white,
                  ),
                ),
              ),
            ],
          );
    return SizedBox(
      width: double.infinity,
      height: 50.h,
      child: outlined
          ? OutlinedButton(
              onPressed: loading ? null : onPressed,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: MmcUi.dark, width: 1.2.w),
                backgroundColor: const Color(0xFFF3EEDC),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              child: child,
            )
          : ElevatedButton(
              onPressed: loading ? null : onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: MmcUi.dark,
                disabledBackgroundColor: MmcUi.dark.withValues(alpha: 0.5),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              child: child,
            ),
    );
  }
}

/// App bar jaisa header (back + title)
PreferredSizeWidget mmcAppBar(BuildContext context, String title) {
  return AppBar(
    backgroundColor: const Color(0xFFF3EEDC),
    elevation: 0,
    scrolledUnderElevation: 0,
    leading: IconButton(
      icon: Icon(
        Icons.arrow_back_ios_new_rounded,
        size: 20.sp,
        color: MmcUi.dark,
      ),
      onPressed: () => Navigator.of(context).maybePop(),
    ),
    titleSpacing: 0,
    title: Text(title, style: MmcUi.t(18, weight: FontWeight.w700)),
  );
}

/// Error + Retry
class MmcErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const MmcErrorView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 40.sp, color: MmcUi.muted),
            SizedBox(height: 12.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: MmcUi.t(15, color: MmcUi.muted),
            ),
            SizedBox(height: 16.h),
            SizedBox(
              width: 160.w,
              child: MmcPrimaryButton(label: 'Retry', onPressed: onRetry),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> mmcCopy(BuildContext context, String text, String what) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('$what copied'),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ),
  );
}

void mmcSnack(BuildContext context, String message, {bool error = false}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: error ? MmcUi.red : MmcUi.green,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// Auto refresh (16 Dec 2026): screen khuli ho to har 30 sec chupchap naya data,
/// aur app background se wapas aate hi turant. Backend ke badlav (approve, receipt, naya bill)
/// bina pull-to-refresh ke dikhen. initState mein start(), dispose mein dispose().
class MmcAutoRefresher with WidgetsBindingObserver {
  final VoidCallback onRefresh;
  final Duration interval;
  Timer? _timer;
  DateTime _last = DateTime.now();

  MmcAutoRefresher(
    this.onRefresh, {
    this.interval = const Duration(seconds: 30),
  });

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(interval, (_) => _fire());
  }

  void _fire() {
    final st = WidgetsBinding.instance.lifecycleState;
    if (st != null && st != AppLifecycleState.resumed) return;
    // resume + timer ek saath -> ek hi baar
    if (DateTime.now().difference(_last) < const Duration(seconds: 5)) return;
    _last = DateTime.now();
    onRefresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _fire();
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
  }
}

/// Screen sabse upar (dikh rahi) hai? Peeche wali screen refresh na kare.
bool mmcIsVisible(BuildContext context) {
  if (!context.mounted) return false;
  return ModalRoute.of(context)?.isCurrent ?? true;
}
