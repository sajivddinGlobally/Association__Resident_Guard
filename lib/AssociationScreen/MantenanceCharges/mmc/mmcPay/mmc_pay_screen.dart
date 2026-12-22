import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'mmc_pay_api.dart';
import 'mmc_payment_status_screen.dart';
import 'mmc_receipt_screen.dart';
import 'mmc_submit_proof_screen.dart';

/// PAY MMC (Figma "Pay MMC"): bill + Association ki payment details
///  Option 1 QR (download / share) · Option 2 UPI ID (copy) · Option 3 Bank transfer (har field alag copy)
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
  bool _qrBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
    _auto.start();
  }

  // Backend ke badlav (approve / reject / receipt) bina refresh ke dikhen
  late final MmcAutoRefresher _auto = MmcAutoRefresher(() {
    if (mmcIsVisible(context) && !_qrBusy) _load(silent: true);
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
      final d = await MmcPayApi.instance.bill(widget.billId);
      if (!mounted) return;
      setState(() => _bill = d);
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  /// UPI app seedha kholna (upi://pay) personal UPI ID par UPI apps block kar dete hain
  /// ("declined for security reasons") - isliye QR download / UPI ID copy se pay.
  Future<void> _downloadQr(String url, {required bool share}) async {
    if (url.isEmpty || _qrBusy) return;
    setState(() => _qrBusy = true);
    try {
      final bytes = Uint8List.fromList(
        await MmcPayApi.instance.downloadBytes(url),
      );
      final name =
          'MMC_QR_${mmcStr(_bill?['bill_no'], 'association').replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}';
      if (!share) {
        try {
          if (!await Gal.hasAccess()) {
            await Gal.requestAccess();
          }
          await Gal.putImageBytes(bytes, name: name);
          if (mounted)
            mmcSnack(
              context,
              'QR saved to your gallery. Open your UPI app → Scan → choose this QR from gallery.',
            );
          return;
        } catch (_) {
          // Gallery permission nahi mili / save nahi hua -> share sheet (wahan se Save / Files)
        }
      }
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$name.png');
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: 'MMC payment QR',
        ),
      );
    } on MmcApiException catch (e) {
      if (mounted) mmcSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted)
        mmcSnack(
          context,
          'QR could not be downloaded. Please try again.',
          error: true,
        );
    } finally {
      if (mounted) setState(() => _qrBusy = false);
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
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MmcPaymentStatusScreen(submissionId: res),
        ),
      );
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
          MaterialPageRoute(
            builder: (_) =>
                MmcPaymentStatusScreen(submissionId: mmcInt(last['id'])!),
          ),
        ),
      );
    } else if (mmcBool(b['can_pay'])) {
      btn = MmcPrimaryButton(
        label: 'I have paid · Submit details',
        icon: Icons.check_circle_outline_rounded,
        onPressed: _submit,
      );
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
                  style: MmcUi.t(30, weight: FontWeight.w700),
                ),
                Text(
                  '${mmcStr(b['month_year'])} · Unit ${mmcStr(b['unit_number'])} · Due ${mmcStr(b['due_date'])}',
                  style: MmcUi.t(13, color: MmcUi.muted),
                ),
                if (mmcBool(b['is_partial']) ||
                    mmcNum(b['fine_amount']) > 0 ||
                    mmcBool(b['has_gst'])) ...[
                  SizedBox(height: 8.h),
                  const Divider(height: 1),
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
                  MmcKv('Bill total', mmcStr(b['formatted_amount'])),
                  if (mmcNum(b['paid_amount']) > 0)
                    MmcKv('Already paid', mmcStr(b['formatted_paid_amount'])),
                  MmcKv('To pay', mmcStr(b['formatted_balance']), strong: true),
                ],
                if (mmcStr(b['fine_note']).isNotEmpty &&
                    mmcNum(b['fine_amount']) <= 0 &&
                    balance > 0) ...[
                  SizedBox(height: 6.h),
                  Text(
                    mmcStr(b['fine_note']),
                    style: MmcUi.t(12, color: MmcUi.amber),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 14.h),

          if (balance > 0 && pd.isEmpty)
            MmcCard(
              color: MmcUi.amberBg,
              borderColor: MmcUi.amberBg,
              child: Text(
                'Your association has not added its payment details yet. Please contact the association.',
                style: MmcUi.t(13, color: MmcUi.amber),
              ),
            ),

          // Owner + Tenant (19 Dec 2026): bill tenant ke naam -> owner sirf dekhta hai (pay options nahi)
          if (mmcStr(b['pay_note']).isNotEmpty) ...[
            MmcCard(
              color: MmcUi.amberBg,
              borderColor: MmcUi.amberBg,
              child: Text(
                mmcStr(b['pay_note']),
                style: MmcUi.t(13, color: MmcUi.amber),
              ),
            ),
            SizedBox(height: 12.h),
          ],
          if (balance > 0 && pd.isNotEmpty && b['is_mine'] != false) ...[
            Text(
              'Pay to ${mmcStr(pd['association_name'], 'your association')}',
              style: MmcUi.t(15, weight: FontWeight.w700),
            ),
            SizedBox(height: 4.h),
            Text(
              'Pay ${mmcStr(b['formatted_balance'])} (or a part) using any option below, then tap "I have paid" and enter the UTR.',
              style: MmcUi.t(13, color: MmcUi.muted),
            ),
            SizedBox(height: 12.h),
            _howToPay(hasQr: hasQr, hasUpi: hasUpi),
            SizedBox(height: 12.h),
            if (hasQr) ...[
              _optionCard(
                title: 'Option ${++opt} · QR Code',
                badge: 'Default',
                child: Column(
                  children: [
                    Text(
                      'Download the QR, then scan it from your gallery in any UPI app',
                      textAlign: TextAlign.center,
                      style: MmcUi.t(13, color: MmcUi.muted),
                    ),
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
                            : SizedBox(
                                width: 220.w,
                                height: 220.w,
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: MmcUi.dark,
                                  ),
                                ),
                              ),
                        errorBuilder: (c, e, s) => SizedBox(
                          width: 220.w,
                          height: 120.h,
                          child: Center(
                            child: Text(
                              'QR could not be loaded',
                              style: MmcUi.t(13, color: MmcUi.muted),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      children: [
                        Expanded(
                          child: MmcPrimaryButton(
                            label: 'Download QR',
                            icon: Icons.download_rounded,
                            loading: _qrBusy,
                            onPressed: () =>
                                _downloadQr(mmcStr(pd['qr_url']), share: false),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: MmcPrimaryButton(
                            label: 'Share QR',
                            icon: Icons.share_rounded,
                            outlined: true,
                            onPressed: _qrBusy
                                ? null
                                : () => _downloadQr(
                                    mmcStr(pd['qr_url']),
                                    share: true,
                                  ),
                          ),
                        ),
                      ],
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
                    _copyRow('UPI ID', mmcStr(pd['upi_id']), big: true),
                    SizedBox(height: 8.h),
                    Text(
                      'Open your UPI app → "Pay to UPI ID" → paste this ID → pay ${mmcStr(b['formatted_balance'])}.',
                      textAlign: TextAlign.center,
                      style: MmcUi.t(12.5, color: MmcUi.muted),
                    ),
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
                    _copyRow('Account holder', mmcStr(pd['account_holder'])),
                    _copyRow('Account no.', mmcStr(pd['account_number'])),
                    _copyRow('IFSC', mmcStr(pd['ifsc'])),
                    _copyRow('Bank', mmcStr(pd['bank_name'])),
                    if (mmcStr(pd['branch']).isNotEmpty)
                      _copyRow('Branch', mmcStr(pd['branch'])),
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
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MmcReceiptScreen(receipt: r),
                    ),
                  ),
                  child: MmcCard(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.receipt_long_rounded,
                          color: MmcUi.green,
                          size: 22.sp,
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mmcStr(r['receipt_no']),
                                style: MmcUi.t(14, weight: FontWeight.w700),
                              ),
                              Text(
                                '${mmcStr(r['payment_date'])} · ${mmcStr(r['payment_method'])}',
                                style: MmcUi.t(12, color: MmcUi.muted),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          mmcStr(r['formatted_amount']),
                          style: MmcUi.t(
                            14,
                            weight: FontWeight.w700,
                            color: MmcUi.green,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: MmcUi.muted,
                          size: 20.sp,
                        ),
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

  /// "Kaise pay karein" - 3 steps (UPI app redirect personal UPI ID par fail hota hai)
  Widget _howToPay({required bool hasQr, required bool hasUpi}) {
    Widget step(String n, String t) => Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20.w,
            height: 20.w,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: MmcUi.dark,
              shape: BoxShape.circle,
            ),
            child: Text(
              n,
              style: MmcUi.t(11, weight: FontWeight.w700, color: Colors.white),
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(child: Text(t, style: MmcUi.t(13))),
        ],
      ),
    );
    final first = hasQr && hasUpi
        ? 'Download the QR or copy the UPI ID / bank details below.'
        : hasQr
        ? 'Download the QR below (or use the bank details).'
        : 'Copy the UPI ID / bank details below.';
    return MmcCard(
      color: const Color(0xFFFFF8E1),
      borderColor: const Color(0xFFF1E2B3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How to pay', style: MmcUi.t(14, weight: FontWeight.w700)),
          SizedBox(height: 8.h),
          step('1', first),
          step(
            '2',
            'Open PhonePe / Google Pay / Paytm / your bank app and pay (scan from gallery or pay to UPI ID).',
          ),
          step(
            '3',
            'Come back here, tap "I have paid" and enter the 12-digit UTR from the payment receipt.',
          ),
        ],
      ),
    );
  }

  /// Ek field + uske aage Copy (sirf value copy hoti hai - "Account no.:" jaise label nahi)
  Widget _copyRow(String label, String value, {bool big = false}) {
    final v = value.trim();
    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.fromLTRB(12.w, 8.h, 4.w, 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: MmcUi.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: MmcUi.t(12, color: MmcUi.muted)),
                SizedBox(height: 2.h),
                SelectableText(
                  v.isEmpty ? '—' : v,
                  style: MmcUi.t(big ? 16 : 15, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
          if (v.isNotEmpty)
            TextButton.icon(
              onPressed: () => mmcCopy(context, v, label),
              icon: Icon(Icons.copy_rounded, size: 16.sp, color: MmcUi.dark),
              label: Text('Copy', style: MmcUi.t(13, weight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }

  Widget _optionCard({
    required String title,
    String? badge,
    required Widget child,
  }) {
    return MmcCard(
      color: const Color(0xFFF3EEDC),
      borderColor: const Color(0xFFE9E1C8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title, style: MmcUi.t(15, weight: FontWeight.w700)),
              ),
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
