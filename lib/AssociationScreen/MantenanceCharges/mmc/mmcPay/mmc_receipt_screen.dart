import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';

import 'mmc_pay_api.dart';

/// PAYMENT RECEIPT (Figma "Payment receipt"). PDF link signed hota hai (60 min) - list se khol ke aaye to taaza.
class MmcReceiptScreen extends StatelessWidget {
  final Map<String, dynamic> receipt;
  const MmcReceiptScreen({super.key, required this.receipt});

  Future<void> _open(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || url.isEmpty) {
      mmcSnack(
        context,
        'Receipt link not available. Please reopen this screen.',
        error: true,
      );
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted)
        mmcSnack(context, 'Could not open the receipt.', error: true);
    } catch (_) {
      if (context.mounted)
        mmcSnack(context, 'Could not open the receipt.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = receipt;
    final full = mmcStr(r['status_label']) == 'Paid';
    return Scaffold(
      backgroundColor: MmcUi.cream,
      appBar: mmcAppBar(context, 'Payment receipt'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
        children: [
          MmcCard(
            color: MmcUi.greenBg,
            borderColor: const Color(0xFFBBF7D0),
            child: Column(
              children: [
                Container(
                  width: 52.w,
                  height: 52.w,
                  decoration: const BoxDecoration(
                    color: MmcUi.green,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 30.sp,
                  ),
                ),
                SizedBox(height: 10.h),
                Text(
                  'Payment Approved',
                  style: MmcUi.t(
                    19,
                    weight: FontWeight.w700,
                    color: MmcUi.green,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Your MMC payment has been verified',
                  style: MmcUi.t(13, color: MmcUi.muted),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          MmcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Receipt ${mmcStr(r['receipt_no'])}',
                  style: MmcUi.t(16, weight: FontWeight.w700),
                ),
                SizedBox(height: 6.h),
                MmcKv('Receipt number', mmcStr(r['receipt_no'])),
                MmcKv('Bill number', mmcStr(r['bill_no'])),
                MmcKv('Billing month', mmcStr(r['month_year'])),
                MmcKv('Unit', mmcStr(r['unit_number'])),
                MmcKv(
                  'Amount paid',
                  mmcStr(r['formatted_amount']),
                  strong: true,
                ),
                MmcKv('Method', mmcStr(r['payment_method'])),
                if (mmcStr(r['transaction_id']).isNotEmpty)
                  MmcKv('UTR', mmcStr(r['transaction_id'])),
                MmcKv('Payment date', mmcStr(r['payment_date'])),
                if (!full && mmcStr(r['formatted_balance_after']).isNotEmpty)
                  MmcKv('Still pending', mmcStr(r['formatted_balance_after'])),
                Padding(
                  padding: EdgeInsets.only(top: 6.h),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Status',
                          style: MmcUi.t(13, color: MmcUi.muted),
                        ),
                      ),
                      MmcStatusChip(
                        statusKey: full ? 'paid' : 'partial',
                        label: full ? 'Paid' : 'Part payment',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          MmcCard(
            color: const Color(0xFFEFF6FF),
            borderColor: const Color(0xFFBFDBFE),
            child: Text(
              'You also received a notification when this payment was approved.',
              style: MmcUi.t(12.5, color: const Color(0xFF1D4ED8)),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MmcPrimaryButton(
                label: 'Download Receipt',
                icon: Icons.download_rounded,
                onPressed: () =>
                    _open(context, mmcStr(r['receipt_download_url'])),
              ),
              SizedBox(height: 10.h),
              MmcPrimaryButton(
                label: 'View Receipt',
                outlined: true,
                icon: Icons.visibility_outlined,
                onPressed: () => _open(context, mmcStr(r['receipt_url'])),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
