import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';

import '../mmc_app_mode.dart';
import '../mmcPay/mmc_pay_api.dart';

/// MMC BILL DETAIL - Association app (website ke bill page jaisa, SIRF DEKHNA)
///  Bill ka hisaab (MMC / GST / fine / paid / baaki), resident, payments + receipts, resident ki bheji details.
///  Cash entry / cancel / reminder -> Stayo website.
/// API: GET /committee/mmc/bills/{id}
class MmcAssocBillScreen extends StatefulWidget {
  final int billId;
  const MmcAssocBillScreen({super.key, required this.billId});

  @override
  State<MmcAssocBillScreen> createState() => _MmcAssocBillScreenState();
}

class _MmcAssocBillScreenState extends State<MmcAssocBillScreen> {
  Map<String, dynamic>? _bill;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _auto.start();
  }

  // Website par approve / cash entry hua -> bina refresh ke dikhe
  late final MmcAutoRefresher _auto = MmcAutoRefresher(() {
    if (mmcIsVisible(context) && !_loading) _load(silent: true);
  });

  @override
  void dispose() {
    _auto.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final d = await MmcPayApi.instance.committee('/bills/${widget.billId}');
      if (!mounted) return;
      setState(() => _bill = d);
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || url.isEmpty) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted)
        mmcSnack(context, 'Could not open the receipt.', error: true);
    } catch (_) {
      if (mounted)
        mmcSnack(context, 'Could not open the receipt.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MmcUi.cream,
      appBar: mmcAppBar(context, 'MMC Bill'),
      body: _loading && _bill == null
          ? const Center(child: CircularProgressIndicator(color: MmcUi.dark))
          : _error != null && _bill == null
          ? MmcErrorView(message: _error!, onRetry: _load)
          : _body(),
    );
  }

  Widget _body() {
    final b = _bill ?? {};
    final block = mmcStr(b['block']);
    final unit = block.isNotEmpty
        ? '$block / ${mmcStr(b['unit_number'])}'
        : mmcStr(b['unit_number']);
    final payments = mmcList(b['payments']);
    final subs = mmcList(b['submissions']);
    final balance = mmcNum(b['balance']);

    return RefreshIndicator(
      color: MmcUi.dark,
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 28.h),
        children: [
          MmcCard(
            borderColor: MmcUi.dark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        mmcStr(b['bill_no']),
                        style: MmcUi.t(13, color: MmcUi.muted),
                      ),
                    ),
                    MmcStatusChip(
                      statusKey: mmcStr(b['display_status']),
                      label: mmcStr(b['display_status_label']),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Text(
                  balance > 0
                      ? mmcStr(b['formatted_balance'])
                      : mmcStr(b['formatted_amount']),
                  style: MmcUi.t(
                    28,
                    weight: FontWeight.w700,
                    color: balance > 0 ? MmcUi.dark : MmcUi.green,
                  ),
                ),
                Text(
                  balance > 0 ? 'Pending' : 'Fully paid',
                  style: MmcUi.t(12.5, color: MmcUi.muted),
                ),
                SizedBox(height: 10.h),
                const Divider(height: 1),
                SizedBox(height: 4.h),
                MmcKv('Unit', unit),
                MmcKv('Month', mmcStr(b['month_year'])),
                MmcKv(
                  'Resident',
                  '${mmcStr(b['resident_name'], '—')}${mmcBool(b['former_resident']) ? ' (former)' : ''}',
                ),
                if (mmcStr(b['resident_phone']).isNotEmpty)
                  MmcKv('Phone', mmcStr(b['resident_phone'])),
                MmcKv('Bill date', mmcStr(b['bill_date'])),
                MmcKv('Due date', mmcStr(b['due_date'])),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          MmcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Amount', style: MmcUi.t(15, weight: FontWeight.w700)),
                SizedBox(height: 4.h),
                if (mmcBool(b['has_gst'])) ...[
                  MmcKv(
                    'MMC (before GST)',
                    '₹${mmcNum(b['base_amount']).toStringAsFixed(2)}',
                  ),
                  MmcKv('GST', mmcStr(b['formatted_gst_amount'])),
                ] else
                  MmcKv('MMC', mmcStr(b['formatted_mmc_amount'])),
                if (mmcNum(b['fine_amount']) > 0)
                  MmcKv('Late fine', mmcStr(b['formatted_fine_amount'])),
                MmcKv(
                  'Bill total',
                  mmcStr(b['formatted_amount']),
                  strong: true,
                ),
                MmcKv('Paid', mmcStr(b['formatted_paid_amount'])),
                MmcKv('Pending', mmcStr(b['formatted_balance']), strong: true),
                if (mmcBool(b['fine_rule_applies']) &&
                    mmcNum(b['fine_amount']) <= 0 &&
                    balance > 0 &&
                    mmcStr(b['fine_deadline']).isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 6.h),
                    child: Text(
                      'Late fine applies if not fully paid by ${mmcStr(b['fine_deadline'])}.',
                      style: MmcUi.t(12, color: MmcUi.amber),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            'Payments & receipts',
            style: MmcUi.t(15, weight: FontWeight.w700),
          ),
          SizedBox(height: 8.h),
          if (payments.isEmpty)
            MmcCard(
              child: Text(
                'No payment recorded yet.',
                style: MmcUi.t(13, color: MmcUi.muted),
              ),
            )
          else
            ...payments.map(
              (p) => Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: MmcCard(
                  padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 8.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.receipt_long_rounded,
                            color: MmcUi.green,
                            size: 20.sp,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              mmcStr(p['receipt_no']),
                              style: MmcUi.t(14, weight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            mmcStr(p['formatted_amount']),
                            style: MmcUi.t(
                              14.5,
                              weight: FontWeight.w700,
                              color: MmcUi.green,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        '${mmcStr(p['payment_date'])} · ${mmcStr(p['payment_method'])}'
                        '${mmcStr(p['transaction_id']).isNotEmpty ? ' · UTR ${mmcStr(p['transaction_id'])}' : ''}',
                        style: MmcUi.t(12, color: MmcUi.muted),
                      ),
                      if (mmcStr(p['receipt_url']).isNotEmpty ||
                          mmcStr(p['receipt_download_url']).isNotEmpty)
                        Row(
                          children: [
                            if (mmcStr(p['receipt_url']).isNotEmpty)
                              TextButton.icon(
                                onPressed: () =>
                                    _open(mmcStr(p['receipt_url'])),
                                icon: Icon(
                                  Icons.visibility_outlined,
                                  size: 16.sp,
                                  color: MmcUi.dark,
                                ),
                                label: Text(
                                  'View',
                                  style: MmcUi.t(13, weight: FontWeight.w700),
                                ),
                              ),
                            if (mmcStr(p['receipt_download_url']).isNotEmpty)
                              TextButton.icon(
                                onPressed: () =>
                                    _open(mmcStr(p['receipt_download_url'])),
                                icon: Icon(
                                  Icons.download_rounded,
                                  size: 16.sp,
                                  color: MmcUi.dark,
                                ),
                                label: Text(
                                  'Download',
                                  style: MmcUi.t(13, weight: FontWeight.w700),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (subs.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Text(
              'Payment details sent by resident',
              style: MmcUi.t(15, weight: FontWeight.w700),
            ),
            SizedBox(height: 8.h),
            ...subs.map((s) {
              final st = mmcStr(s['status']);
              return Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: MmcCard(
                  padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 8.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              mmcStr(s['formatted_amount']),
                              style: MmcUi.t(15, weight: FontWeight.w700),
                            ),
                          ),
                          MmcStatusChip(
                            statusKey: st == 'submitted'
                                ? 'under_verification'
                                : st,
                            label: mmcStr(s['status_label']),
                          ),
                        ],
                      ),
                      MmcKv('UTR', mmcStr(s['transaction_id'])),
                      MmcKv('Method', mmcStr(s['payment_method'])),
                      MmcKv('Paid on', mmcStr(s['payment_date'])),
                      MmcKv('Submitted', mmcStr(s['submitted_at'])),
                      if (mmcStr(s['formatted_approved_amount']).isNotEmpty &&
                          st == 'approved')
                        MmcKv(
                          'Approved',
                          mmcStr(s['formatted_approved_amount']),
                        ),
                      if (mmcStr(s['reject_reason']).isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: 4.h, bottom: 4.h),
                          child: Text(
                            'Reason: ${mmcStr(s['reject_reason'])}',
                            style: MmcUi.t(12.5, color: MmcUi.red),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ],
          SizedBox(height: 10.h),
          MmcCard(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            color: MmcUi.amberBg,
            borderColor: MmcUi.amberBg,
            child: Text(
              kMmcWebsiteNote,
              style: MmcUi.t(12, color: MmcUi.amber),
            ),
          ),
        ],
      ),
    );
  }
}
