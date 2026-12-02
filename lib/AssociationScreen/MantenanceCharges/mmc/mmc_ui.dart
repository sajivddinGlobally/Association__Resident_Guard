import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:property_association_or_resident/Core/AuthService/AuthServiceProvider.dart';

/// MMC (Monthly Service Charges) - nayi screens ka common hissa:
/// rang, status pill, chhote helpers aur data providers.
/// Data sirf naye "padhne wale" APIs se aata hai:
///   GET /committee/charges/collection   (poori society + saare flats)
///   GET /committee/charges/units/{id}   (ek flat ka poora hisaab)
/// Payment / reminder purane APIs se hi hote hain (flow wahi).

class MmcColors {
  static const dark = Color(0xFF101C16);
  static const darkCard = Color(0xFF1C2B23);
  static const darkBorder = Color(0xFF34443B);
  static const gold = Color(0xFFD5A52C);
  static const goldText = Color(0xFF8A6500);
  static const bg = Color(0xFFF5F3EC);
  static const card = Colors.white;
  static const border = Color(0xFFE6E1D3);
  static const divider = Color(0xFFEFEBE0);
  static const chip = Color(0xFFF1EEE4);
  static const text = Color(0xFF101C16);
  static const muted = Color(0xFF4F5752);
  static const onDarkMuted = Color(0xFFC8C8C1);
  static const green = Color(0xFF15803D);
  static const greenBar = Color(0xFF22C55E);
  static const amber = Color(0xFF92400E);
  static const amberSoft = Color(0xFFFFFBEB);
  static const red = Color(0xFFB91C1C);
  static const redSoft = Color(0xFFFEF2F2);
  static const online = Color(0xFF2563EB);
  static const onlineText = Color(0xFF1D4ED8);
  static const onlineSoft = Color(0xFFDBEAFE);
}

/// Riverpod: society ka collection (mahine ke hisaab se). "" = sabse naya mahina.
final mmcCollectionProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, month) async {
      return ref.read(authServiceProvider).getMmcCollection(monthYear: month);
    });

/// Riverpod: ek flat ka poora MMC hisaab.
final mmcUnitDetailProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, int>((ref, propertyId) async {
      return ref.read(authServiceProvider).getMmcUnitDetail(propertyId: propertyId);
    });

// ---------------------------------------------------------------------------
// Chhote helpers (API ka data kabhi null / alag type ho to bhi crash na ho)
// ---------------------------------------------------------------------------

String mmcStr(dynamic v, [String fallback = ""]) {
  if (v == null) return fallback;
  final s = v.toString();
  return s.isEmpty ? fallback : s;
}

num mmcNum(dynamic v) {
  if (v is num) return v;
  return num.tryParse(v?.toString() ?? "") ?? 0;
}

int? mmcInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? "");
}

bool mmcBool(dynamic v) => v == true || v == 1 || v == "1" || v == "true";

Map<String, dynamic> mmcMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> mmcList(dynamic v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : <Map<String, dynamic>>[];

Color mmcHex(dynamic hex, Color fallback) {
  final h = (hex ?? "").toString().replaceAll("#", "").trim();
  if (h.length == 6) {
    final v = int.tryParse("FF$h", radix: 16);
    if (v != null) return Color(v);
  }
  return fallback;
}

/// Paisa kis rang mein: Outstanding = amber (warning), Overdue / Defaulter = red, kuch baaki nahi = green
Color mmcAmountColor(String status, num amount) {
  if (amount <= 0) return MmcColors.green;
  if (status == "outstanding") return MmcColors.amber;
  return MmcColors.red;
}

/// ₹2,500 (Indian grouping, bina paise)
String mmcMoney(num v) {
  final n = v.round().abs();
  final s = n.toString();
  String out;
  if (s.length <= 3) {
    out = s;
  } else {
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    out = "${parts.join(",")},$last3";
  }
  return "${v < 0 ? "-" : ""}₹$out";
}

TextStyle mmcText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = MmcColors.text,
  double? height,
}) {
  return GoogleFonts.outfit(
    fontSize: size.sp,
    fontWeight: weight,
    color: color,
    height: height,
  );
}

/// Status pill (rang API se: status_color / status_bg)
class MmcStatusPill extends StatelessWidget {
  final Map<String, dynamic> row;
  final double fontSize;
  const MmcStatusPill({super.key, required this.row, this.fontSize = 12});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: mmcHex(row["status_bg"], const Color(0xFFF3F4F6)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        mmcStr(row["status_label"], "—"),
        style: mmcText(
          fontSize,
          weight: FontWeight.w600,
          color: mmcHex(row["status_color"], const Color(0xFF4B5563)),
        ),
      ),
    );
  }
}

/// Online / Cash jaisa chhota tag
class MmcModeTag extends StatelessWidget {
  final String mode;
  final bool online;
  const MmcModeTag({super.key, required this.mode, required this.online});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: online ? MmcColors.onlineSoft : MmcColors.chip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        mode,
        style: mmcText(
          11,
          weight: FontWeight.w600,
          color: online ? MmcColors.onlineText : const Color(0xFF5C4A12),
        ),
      ),
    );
  }
}

/// Safed card (sab sections isi mein)
class MmcCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const MmcCard({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: MmcColors.card,
        border: Border.all(color: MmcColors.border),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: child,
    );
  }
}

/// Dark header ka back button
class MmcBackButton extends StatelessWidget {
  const MmcBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: "Back",
      child: InkWell(
        onTap: () => Navigator.maybePop(context),
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          width: 44.w,
          height: 44.w,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF2C3A32)),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Icon(Icons.arrow_back, color: Colors.white, size: 20.sp),
        ),
      ),
    );
  }
}

/// Loading / error / khaali - sab screens ek jaisa
class MmcStateView extends StatelessWidget {
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  const MmcStateView({super.key, this.loading = false, this.error, this.onRetry});

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 60.h),
        child: const Center(
          child: CircularProgressIndicator(color: MmcColors.dark),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 48.h, horizontal: 24.w),
      child: Column(
        children: [
          Icon(Icons.cloud_off_outlined, size: 36.sp, color: MmcColors.muted),
          SizedBox(height: 12.h),
          Text(
            error ?? "Something went wrong",
            textAlign: TextAlign.center,
            style: mmcText(14, color: MmcColors.muted),
          ),
          if (onRetry != null) ...[
            SizedBox(height: 14.h),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: MmcColors.text,
                side: const BorderSide(color: MmcColors.border),
                minimumSize: Size(120.w, 44.h),
              ),
              child: Text("Retry", style: mmcText(14, weight: FontWeight.w600)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Dio / koi bhi error -> saaf message
String mmcErrorText(Object e) {
  final s = e.toString();
  if (s.contains("SocketException") || s.contains("connection")) {
    return "No internet connection. Please try again.";
  }
  return "Unable to load MMC data. Please try again.";
}
