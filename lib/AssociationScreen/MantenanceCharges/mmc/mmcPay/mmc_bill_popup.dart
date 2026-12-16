import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive/hive.dart';

import 'mmc_pay_api.dart';
import 'mmc_pay_screen.dart';

/// App kholte hi: koi baaki MMC bill (jiska payment abhi submit nahi hua) ho to sundar popup -
/// amount, due date aur Association ki payment details ka chhota preview + "Pay now".
/// Ek bill ka popup din mein sirf ek baar (Hive). Kabhi error nahi dikhata (chupchaap skip).
class MmcBillPopup {
  static bool _checking = false;
  static const _seenKey = 'mmc_popup_seen';

  static Future<void> checkAndShow(BuildContext context) async {
    if (_checking) return;
    _checking = true;
    try {
      final d = await MmcPayApi.instance.popup();
      if (d['show'] != true || !context.mounted) return;
      final bill = mmcMap(d['bill']);
      final billId = mmcInt(bill['id']);
      if (billId == null) return;

      final box = Hive.isBoxOpen("associationdata") ? Hive.box("associationdata") : await Hive.openBox("associationdata");
      final now = DateTime.now();
      final today = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final seenToday = '$billId|$today';
      if (box.get(_seenKey) == seenToday) return;
      await box.put(_seenKey, seenToday);
      if (!context.mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) => _PopupDialog(data: d, onPay: () {
          Navigator.of(dialogContext).pop();
          if (context.mounted) {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => MmcPayScreen(billId: billId)));
          }
        }),
      );
    } catch (_) {
      // popup optional hai - error par kuch nahi
    } finally {
      _checking = false;
    }
  }
}

class _PopupDialog extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onPay;
  const _PopupDialog({required this.data, required this.onPay});

  @override
  Widget build(BuildContext context) {
    final b = mmcMap(data['bill']);
    final pd = mmcMap(data['payment_details']);
    final count = mmcInt(data['unpaid_count']) ?? 1;
    final display = mmcStr(b['display_status']);
    return Dialog(
      backgroundColor: MmcUi.cream,
      insetPadding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 24.h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 18.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(color: MmcUi.dark, borderRadius: BorderRadius.circular(12.r)),
                    child: Icon(Icons.receipt_long_rounded, color: const Color(0xFFF3D27A), size: 24.sp),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(display == 'rejected' ? 'Payment needs attention' : 'MMC bill to pay',
                            style: MmcUi.t(18, weight: FontWeight.w700)),
                        Text('${mmcStr(b['month_year'])} · Unit ${mmcStr(b['unit_number'])}', style: MmcUi.t(13, color: MmcUi.muted)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, size: 22.sp, color: MmcUi.muted),
                    tooltip: 'Close',
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(color: MmcUi.dark, borderRadius: BorderRadius.circular(14.r)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Amount to pay', style: MmcUi.t(13, color: Colors.white70)),
                    SizedBox(height: 4.h),
                    Text(mmcStr(b['formatted_balance']), style: MmcUi.t(30, weight: FontWeight.w700, color: Colors.white)),
                    SizedBox(height: 4.h),
                    Text('Due ${mmcStr(b['due_date'])} · ${mmcStr(b['bill_no'])}', style: MmcUi.t(13, color: Colors.white70)),
                    if (count > 1) ...[
                      SizedBox(height: 6.h),
                      Text('$count bills pending · total ${mmcStr(data['formatted_total_due'])}',
                          style: MmcUi.t(12.5, color: const Color(0xFFF3D27A))),
                    ],
                  ],
                ),
              ),
              if (display == 'rejected' && mmcStr(mmcMap(b['last_submission'])['reject_reason']).isNotEmpty) ...[
                SizedBox(height: 10.h),
                Text('Rejected: ${mmcStr(mmcMap(b['last_submission'])['reject_reason'])}', style: MmcUi.t(13, color: MmcUi.red)),
              ],
              if (mmcStr(b['fine_note']).isNotEmpty) ...[
                SizedBox(height: 10.h),
                Text(mmcStr(b['fine_note']), style: MmcUi.t(12.5, color: mmcNum(b['fine_amount']) > 0 ? MmcUi.red : MmcUi.amber)),
              ],
              SizedBox(height: 14.h),
              Text('Pay directly to ${mmcStr(pd['association_name'], 'your association')}', style: MmcUi.t(14, weight: FontWeight.w700)),
              SizedBox(height: 6.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 6.h,
                children: [
                  if (mmcBool(pd['has_qr'])) _chip(Icons.qr_code_2_rounded, 'UPI QR'),
                  if (mmcBool(pd['has_upi'])) _chip(Icons.alternate_email_rounded, mmcStr(pd['upi_id'])),
                  if (mmcBool(pd['has_bank'])) _chip(Icons.account_balance_rounded, mmcStr(pd['bank_name'], 'Bank transfer')),
                ],
              ),
              SizedBox(height: 18.h),
              MmcPrimaryButton(label: 'Pay now', icon: Icons.arrow_forward_rounded, onPressed: onPay),
              SizedBox(height: 6.h),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Later', style: MmcUi.t(14, weight: FontWeight.w600, color: MmcUi.muted)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String text) => Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: MmcUi.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15.sp, color: MmcUi.dark),
            SizedBox(width: 5.w),
            Text(text, style: MmcUi.t(12.5, weight: FontWeight.w600)),
          ],
        ),
      );
}
