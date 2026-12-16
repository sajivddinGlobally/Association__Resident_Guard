import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:property_association_or_resident/Core/AuthService/AuthServiceProvider.dart';

import 'mmc_app_mode.dart';
import 'mmc_ui.dart';

/// MMC PAYMENTS (Association app - SIRF DEKHNA):
///  - Pending verification (resident ne bheja, website par approve / reject hoga)
///  - Approved / Rejected
///  - Receipts (View / Download)
/// APIs (GET): /committee/mmc/overview, /committee/mmc/submissions?status=, /committee/mmc/receipts
const String _kApi = 'https://admin.ascentpms.care/rahhul/api/v1/committee/mmc';

class MmcPaymentsViewScreen extends ConsumerStatefulWidget {
  const MmcPaymentsViewScreen({super.key});

  @override
  ConsumerState<MmcPaymentsViewScreen> createState() =>
      _MmcPaymentsViewScreenState();
}

class _MmcPaymentsViewScreenState extends ConsumerState<MmcPaymentsViewScreen> {
  static const _tabs = [
    ['submitted', 'Pending'],
    ['approved', 'Approved'],
    ['rejected', 'Rejected'],
    ['receipts', 'Receipts'],
  ];
  String _tab = 'submitted';
  Map<String, dynamic>? _overview;
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, dynamic>? q,
  ]) async {
    final dio = ref.read(authServiceProvider).dio;
    if (dio == null) throw Exception('Not logged in');
    final res = await dio.get('$_kApi$path', queryParameters: q);
    final body = res.data;
    if (body is Map && body['status'] == false) {
      throw Exception(mmcStr(body['message'], 'Unable to load MMC data.'));
    }
    if (body is Map && body['data'] is Map)
      return Map<String, dynamic>.from(body['data'] as Map);
    throw Exception('Unable to load MMC data.');
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ov = await _get('/overview');
      final d = _tab == 'receipts'
          ? await _get('/receipts', {'per_page': 50})
          : await _get('/submissions', {'status': _tab});
      if (!mounted) return;
      setState(() {
        _overview = ov;
        _rows = mmcList(d['records']);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = mmcErrorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || url.isEmpty) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // ignore
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = mmcMap(_overview?['kpis']);
    return Scaffold(
      backgroundColor: MmcColors.bg,
      appBar: AppBar(
        backgroundColor: MmcColors.dark,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'MMC Payments',
          style: mmcText(18, weight: FontWeight.w700, color: Colors.white),
        ),
      ),
      body: RefreshIndicator(
        color: MmcColors.dark,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 28.h),
          children: [
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: MmcColors.amberSoft,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.language_rounded,
                    size: 20.sp,
                    color: MmcColors.amber,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      kMmcWebsiteNote,
                      style: mmcText(12.5, color: MmcColors.amber),
                    ),
                  ),
                ],
              ),
            ),
            if (_overview != null) ...[
              SizedBox(height: 12.h),
              Row(
                children: [
                  _kpi(
                    'Awaiting\nverification',
                    mmcStr(k['awaiting_verification'], '0'),
                  ),
                  SizedBox(width: 8.w),
                  _kpi(
                    'Collection\n(month)',
                    mmcStr(k['formatted_collected'], '₹0'),
                  ),
                  SizedBox(width: 8.w),
                  _kpi(
                    'Outstanding\n(total)',
                    mmcStr(k['formatted_outstanding_total'], '₹0'),
                  ),
                ],
              ),
            ],
            SizedBox(height: 14.h),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _tabs.map((t) {
                  final on = _tab == t[0];
                  return Padding(
                    padding: EdgeInsets.only(right: 8.w),
                    child: ChoiceChip(
                      label: Text(
                        t[1],
                        style: mmcText(
                          13,
                          weight: FontWeight.w600,
                          color: on ? Colors.white : MmcColors.text,
                        ),
                      ),
                      selected: on,
                      selectedColor: MmcColors.dark,
                      backgroundColor: Colors.white,
                      showCheckmark: false,
                      onSelected: (_) {
                        if (on) return;
                        setState(() {
                          _tab = t[0];
                          _rows = [];
                        });
                        _load();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            SizedBox(height: 12.h),
            if (_loading && _rows.isEmpty)
              const MmcStateView(loading: true)
            else if (_error != null && _rows.isEmpty)
              MmcStateView(error: _error, onRetry: _load)
            else if (_rows.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 40.h),
                child: Center(
                  child: Text(
                    'Nothing here yet.',
                    style: mmcText(14, color: MmcColors.muted),
                  ),
                ),
              )
            else
              ..._rows.map(
                (r) => Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: _tab == 'receipts' ? _receipt(r) : _submission(r),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _kpi(String label, String value) => Expanded(
    child: Container(
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: MmcColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: mmcText(11, color: MmcColors.muted)),
          SizedBox(height: 4.h),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: mmcText(16, weight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );

  Widget _card(Widget child) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(14.w),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14.r),
      border: Border.all(color: MmcColors.border),
    ),
    child: child,
  );

  Widget _pill(String text, Color fg, Color bg) => Container(
    padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20.r),
    ),
    child: Text(
      text,
      style: mmcText(11.5, weight: FontWeight.w700, color: fg),
    ),
  );

  Widget _submission(Map<String, dynamic> s) {
    final st = mmcStr(s['status']);
    final pill = st == 'approved'
        ? _pill('Approved', MmcColors.green, const Color(0xFFDCFCE7))
        : st == 'rejected'
        ? _pill('Rejected', MmcColors.red, MmcColors.redSoft)
        : _pill('Under Verification', MmcColors.amber, const Color(0xFFFEF3C7));
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${mmcStr(s['unit_number'])} · ${mmcStr(s['resident_name'], '—')}',
                  style: mmcText(15, weight: FontWeight.w700),
                ),
              ),
              pill,
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            '${mmcStr(s['bill_no'])} · ${mmcStr(s['month_year'])}',
            style: mmcText(12.5, color: MmcColors.muted),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${mmcStr(s['payment_method'])} · Txn ${mmcStr(s['transaction_id'])}',
                  style: mmcText(13),
                ),
              ),
              Text(
                mmcStr(s['formatted_amount']),
                style: mmcText(15, weight: FontWeight.w700),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          Text(
            'Paid ${mmcStr(s['payment_date'])} · Submitted ${mmcStr(s['submitted_at'])}',
            style: mmcText(12, color: MmcColors.muted),
          ),
          if (st == 'approved' && mmcStr(s['receipt_no']).isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 4.h),
              child: Text(
                'Receipt ${mmcStr(s['receipt_no'])}${mmcStr(s['formatted_approved_amount']).isNotEmpty ? ' · approved ${mmcStr(s['formatted_approved_amount'])}' : ''}',
                style: mmcText(12.5, color: MmcColors.green),
              ),
            ),
          if (st == 'rejected' && mmcStr(s['reject_reason']).isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 4.h),
              child: Text(
                'Reason: ${mmcStr(s['reject_reason'])}',
                style: mmcText(12.5, color: MmcColors.red),
              ),
            ),
        ],
      ),
    );
  }

  Widget _receipt(Map<String, dynamic> r) {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  mmcStr(r['receipt_no']),
                  style: mmcText(15, weight: FontWeight.w700),
                ),
              ),
              Text(
                mmcStr(r['formatted_amount']),
                style: mmcText(
                  15,
                  weight: FontWeight.w700,
                  color: MmcColors.green,
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            '${mmcStr(r['unit_number'])} · ${mmcStr(r['resident_name'], '—')} · ${mmcStr(r['month_year'])}',
            style: mmcText(13),
          ),
          Text(
            '${mmcStr(r['payment_date'])} · ${mmcStr(r['payment_method'])}${mmcStr(r['transaction_id']).isNotEmpty ? ' · ${mmcStr(r['transaction_id'])}' : ''}',
            style: mmcText(12, color: MmcColors.muted),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              if (mmcStr(r['receipt_url']).isNotEmpty)
                TextButton.icon(
                  onPressed: () => _openUrl(mmcStr(r['receipt_url'])),
                  icon: Icon(
                    Icons.visibility_outlined,
                    size: 17.sp,
                    color: MmcColors.text,
                  ),
                  label: Text(
                    'View',
                    style: mmcText(13, weight: FontWeight.w600),
                  ),
                ),
              if (mmcStr(r['receipt_download_url']).isNotEmpty)
                TextButton.icon(
                  onPressed: () => _openUrl(mmcStr(r['receipt_download_url'])),
                  icon: Icon(
                    Icons.download_rounded,
                    size: 17.sp,
                    color: MmcColors.text,
                  ),
                  label: Text(
                    'Download',
                    style: mmcText(13, weight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
