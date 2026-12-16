import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';

import 'mmc_pay_api.dart';
import 'mmc_payment_status_screen.dart';
import 'mmc_receipt_screen.dart';
import 'mmc_submit_proof_screen.dart';

/// PAY MMC (Figma "Pay MMC"): bill + Association ki payment details
///  Option 1 QR (default) · Option 2 UPI ID (copy / UPI app) · Option 3 Bank transfer (copy)
///  -> "I have paid · Submit details"
class MmcPayScreen extends StatefulWidget {
  final int billId;
  const MmcPayScreen({super.key, required this.billId});

  @override
  State<MmcPayScreen> createState() => _MmcPayScreenState();
}

class _MmcPayScreenState extends State<MmcPayScreen> {
  Map<String, dynamic>? _bill;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await MmcPayApi.instance.bill(widget.billId);
      if (!mounted) return;
      setState(() => _bill = d);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openUpiApp(String link) async {
    final uri = Uri.tryParse(link);
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) mmcSnack(context, 'No UPI app found. Please scan the QR or copy the UPI ID.', error: true);
    } catch (_) {
      if (mounted) mmcSnack(context, 'No UPI app found. Please scan the QR or copy the UPI ID.', error: true);
    }
  }

  Future<void> _submit() async {
    final b = _bill;
    if (b == null) return;
    final res = await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (_) => MmcSubmitProofScreen(bill: b)),
    );
    if (!mounted) return;
    if (res != null) {
      // Submit ho gaya -> status screen
      await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MmcPaymentStatusScreen(submissionId: res)));
    } else {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MmcUi.cream,
      appBar: mmcAppBar(context, 'Pay MMC'),
      body: _loading && _bill == null
          ? const Center(child: CircularProgressIndicator(color: MmcUi.dark))
          : _error != null && _bill == null
              ? MmcErrorView(message: _error!, onRetry: _load)
              : _body(),
      bottomNavigationBar: _bottom(),
    );
  }

  Widget? _bottom() {
    final b = _bill;
    if (b == null) return null;
    final last = mmcMap(b['last_submission']);
    final display = mmcStr(b['display_status']);
    Widget btn;
    if (display == 'under_verification' && mmcInt(last['id']) != null) {
      btn = MmcPrimaryButton(
        label: 'View payment status',
        icon: Icons.hourglass_top_rounded,
        onPressed: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => MmcPaymentStatusScreen(submissionId: mmcInt(last['id'])!)),
        ),
      );
    } else if (mmcBool(b['can_pay'])) {
      btn = MmcPrimaryButton(label: 'I have paid · Submit details', icon: Icons.check_circle_outline_rounded, onPressed: _submit);
    } else {
      return null;
    }
    return SafeArea(
      top: false,
      child: Container(
        color: MmcUi.cream,
        padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h),
        child: btn,
      ),
    );
  }

  Widget _body() {
    final b = _bill ?? {};
    final pd = mmcMap(b['payment_details']);
    final hasQr = mmcBool(pd['has_qr']) && mmcStr(pd['qr_url']).isNotEmpty;
    final hasUpi = mmcStr(pd['upi_id']).isNotEmpty;
    final hasBank = mmcBool(pd['has_bank']);
    final upiLink = mmcStr(b['upi_pay_link']);
    final receipts = mmcList(b['receipts']);
    final balance = mmcNum(b['balance']);
    var opt = 0;

    return RefreshIndicator(
      color: MmcUi.dark,
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
        children: [
          // Bill card
          MmcCard(
            borderColor: MmcUi.dark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(mmcStr(b['bill_no']), style: MmcUi.t(13, color: MmcUi.muted))),
                    MmcStatusChip(statusKey: mmcStr(b['display_status']), label: mmcStr(b['display_status_label'])),
                  ],
                ),
                SizedBox(height: 6.h),
                Text(balance > 0 ? mmcStr(b['formatted_balance']) : mmcStr(b['formatted_amount']),
                    style: MmcUi.t(30, weight: FontWeight.w700)),
                Text('${mmcStr(b['month_year'])} · Unit ${mmcStr(b['unit_number'])} · Due ${mmcStr(b['due_date'])}',
                    style: MmcUi.t(13, color: MmcUi.muted)),
                if (mmcBool(b['is_partial']) || mmcNum(b['fine_amount']) > 0 || mmcBool(b['has_gst'])) ...[
                  SizedBox(height: 8.h),
                  const Divider(height: 1),
                  SizedBox(height: 4.h),
                  if (mmcBool(b['has_gst'])) ...[
                    MmcKv('MMC (before GST)', '₹${mmcNum(b['base_amount']).toStringAsFixed(2)}'),
                    MmcKv('GST', mmcStr(b['formatted_gst_amount'])),
                  ] else
                    MmcKv('MMC', mmcStr(b['formatted_mmc_amount'])),
                  if (mmcNum(b['fine_amount']) > 0) MmcKv('Late fine', mmcStr(b['formatted_fine_amount'])),
                  MmcKv('Bill total', mmcStr(b['formatted_amount'])),
                  if (mmcNum(b['paid_amount']) > 0) MmcKv('Already paid', mmcStr(b['formatted_paid_amount'])),
                  MmcKv('To pay', mmcStr(b['formatted_balance']), strong: true),
                ],
                if (mmcStr(b['fine_note']).isNotEmpty && mmcNum(b['fine_amount']) <= 0 && balance > 0) ...[
                  SizedBox(height: 6.h),
                  Text(mmcStr(b['fine_note']), style: MmcUi.t(12, color: MmcUi.amber)),
                ],
              ],
            ),
          ),
          SizedBox(height: 14.h),

          if (balance > 0 && pd.isEmpty)
            MmcCard(
              color: MmcUi.amberBg,
              borderColor: MmcUi.amberBg,
              child: Text('Your association has not added its payment details yet. Please contact the association.',
                  style: MmcUi.t(13, color: MmcUi.amber)),
            ),

          if (balance > 0 && pd.isNotEmpty) ...[
            Text('Pay to ${mmcStr(pd['association_name'], 'your association')}', style: MmcUi.t(15, weight: FontWeight.w700)),
            SizedBox(height: 4.h),
            Text('Pay ${mmcStr(b['formatted_balance'])} (or a part) using any option below, then tap "I have paid".',
                style: MmcUi.t(13, color: MmcUi.muted)),
            SizedBox(height: 12.h),
            if (hasQr) ...[
              _optionCard(
                title: 'Option ${++opt} · QR Code',
                badge: 'Default',
                child: Column(
                  children: [
                    Text('Scan and pay using any UPI app', style: MmcUi.t(13, color: MmcUi.muted)),
                    SizedBox(height: 10.h),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10.r),
                      child: Image.network(
                        mmcStr(pd['qr_url']),
                        width: 220.w,
                        height: 220.w,
                        fit: BoxFit.contain,
                        loadingBuilder: (c, child, p) => p == null
                            ? child
                            : SizedBox(width: 220.w, height: 220.w, child: const Center(child: CircularProgressIndicator(color: MmcUi.dark))),
                        errorBuilder: (c, e, s) => SizedBox(
                          width: 220.w,
                          height: 120.h,
                          child: Center(child: Text('QR could not be loaded', style: MmcUi.t(13, color: MmcUi.muted))),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
            ],
            if (hasUpi) ...[
              _optionCard(
                title: 'Option ${++opt} · UPI ID',
                child: Column(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                      decoration: BoxDecoration(color: const Color(0xFFF6F7F9), borderRadius: BorderRadius.circular(10.r)),
                      child: Row(
                        children: [
                          Expanded(child: SelectableText(mmcStr(pd['upi_id']), style: MmcUi.t(15, weight: FontWeight.w700))),
                          TextButton(
                            onPressed: () => mmcCopy(context, mmcStr(pd['upi_id']), 'UPI ID'),
                            child: Text('Copy', style: MmcUi.t(14, weight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ),
                    if (upiLink.isNotEmpty) ...[
                      SizedBox(height: 10.h),
                      MmcPrimaryButton(
                        label: 'Pay ${mmcStr(b['formatted_balance'])} with UPI app',
                        outlined: true,
                        icon: Icons.open_in_new_rounded,
                        onPressed: () => _openUpiApp(upiLink),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 12.h),
            ],
            if (hasBank) ...[
              _optionCard(
                title: 'Option ${++opt} · Bank transfer',
                child: Column(
                  children: [
                    MmcKv('Account holder', mmcStr(pd['account_holder'])),
                    MmcKv('Bank', mmcStr(pd['bank_name'])),
                    MmcKv('Account no.', mmcStr(pd['account_number'])),
                    MmcKv('IFSC', mmcStr(pd['ifsc'])),
                    if (mmcStr(pd['branch']).isNotEmpty) MmcKv('Branch', mmcStr(pd['branch'])),
                    SizedBox(height: 8.h),
                    MmcPrimaryButton(
                      label: 'Copy account details',
                      outlined: true,
                      icon: Icons.copy_rounded,
                      onPressed: () => mmcCopy(
                        context,
                        'Account holder: ${mmcStr(pd['account_holder'])}\nBank: ${mmcStr(pd['bank_name'])}\n'
                        'Account no.: ${mmcStr(pd['account_number'])}\nIFSC: ${mmcStr(pd['ifsc'])}'
                        '${mmcStr(pd['branch']).isNotEmpty ? '\nBranch: ${mmcStr(pd['branch'])}' : ''}',
                        'Account details',
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
            ],
          ],

          if (receipts.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text('Receipts', style: MmcUi.t(15, weight: FontWeight.w700)),
            SizedBox(height: 8.h),
            ...receipts.map(
              (r) => Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14.r),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MmcReceiptScreen(receipt: r))),
                  child: MmcCard(
                    padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                    child: Row(
                      children: [
                        Icon(Icons.receipt_long_rounded, color: MmcUi.green, size: 22.sp),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(mmcStr(r['receipt_no']), style: MmcUi.t(14, weight: FontWeight.w700)),
                              Text('${mmcStr(r['payment_date'])} · ${mmcStr(r['payment_method'])}', style: MmcUi.t(12, color: MmcUi.muted)),
                            ],
                          ),
                        ),
                        Text(mmcStr(r['formatted_amount']), style: MmcUi.t(14, weight: FontWeight.w700, color: MmcUi.green)),
                        Icon(Icons.chevron_right_rounded, color: MmcUi.muted, size: 20.sp),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _optionCard({required String title, String? badge, required Widget child}) {
    return MmcCard(
      color: const Color(0xFFF3EEDC),
      borderColor: const Color(0xFFE9E1C8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: MmcUi.t(15, weight: FontWeight.w700))),
              if (badge != null) MmcStatusChip(statusKey: 'paid', label: badge),
            ],
          ),
          SizedBox(height: 10.h),
          Center(child: child),
        ],
      ),
    );
  }
}
