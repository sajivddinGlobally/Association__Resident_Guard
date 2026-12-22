import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'mmc_pay_api.dart';
import 'mmc_pay_screen.dart';
import 'mmc_payment_status_screen.dart';
import 'mmc_receipt_screen.dart';

/// MMC BILLS (Figma "MMC Bills"): current / baaki bills (Pay Now / View status) + pichhle bills.
class MmcBillsScreen extends StatefulWidget {
  const MmcBillsScreen({super.key});

  @override
  State<MmcBillsScreen> createState() => _MmcBillsScreenState();
}

class _MmcBillsScreenState extends State<MmcBillsScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    _auto.start();
  }

  // Backend ke badlav (approve / reject / receipt) bina refresh ke dikhen
  late final MmcAutoRefresher _auto = MmcAutoRefresher(() {
    if (mmcIsVisible(context)) _load(silent: true);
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
      final d = await MmcPayApi.instance.bills();
      if (!mounted) return;
      setState(() => _data = d);
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  Future<void> _openBill(Map<String, dynamic> b) async {
    final id = mmcInt(b['id']);
    if (id == null) return;
    final last = mmcMap(b['last_submission']);
    final display = mmcStr(b['display_status']);
    if (display == 'under_verification' && mmcInt(last['id']) != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              MmcPaymentStatusScreen(submissionId: mmcInt(last['id'])!),
        ),
      );
    } else if (mmcNum(b['balance']) <= 0) {
      final receipt = mmcMap(last['receipt']);
      if (receipt.isNotEmpty) {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MmcReceiptScreen(receipt: receipt)),
        );
      } else {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MmcPayScreen(billId: id)),
        );
      }
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MmcPayScreen(billId: id)),
      );
    }
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MmcUi.cream,
      appBar: mmcAppBar(context, 'MMC Bills'),
      body: _loading && _data == null
          ? const Center(child: CircularProgressIndicator(color: MmcUi.dark))
          : _error != null && _data == null
          ? MmcErrorView(message: _error!, onRetry: _load)
          : RefreshIndicator(
              color: MmcUi.dark,
              onRefresh: _load,
              child: _body(),
            ),
    );
  }

  Widget _body() {
    final d = _data ?? {};
    if (d['has_flat'] == false) {
      return ListView(
        padding: EdgeInsets.all(20.w),
        children: [
          SizedBox(height: 60.h),
          Icon(Icons.apartment_rounded, size: 44.sp, color: MmcUi.muted),
          SizedBox(height: 12.h),
          Text(
            mmcStr(
              d['message'],
              'Your account is not linked to a society flat yet.',
            ),
            textAlign: TextAlign.center,
            style: MmcUi.t(15, color: MmcUi.muted),
          ),
        ],
      );
    }
    final unpaid = mmcList(d['unpaid']);
    final all = mmcList(d['bills']);
    final unpaidIds = unpaid.map((e) => mmcInt(e['id'])).toSet();
    final previous = all
        .where((b) => !unpaidIds.contains(mmcInt(b['id'])))
        .toList();
    final summary = mmcMap(d['summary']);

    return ListView(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 30.h),
      children: [
        if (d['payment_details_ready'] == false && unpaid.isNotEmpty) ...[
          MmcCard(
            color: MmcUi.amberBg,
            borderColor: MmcUi.amberBg,
            child: Text(
              'Your association has not added its payment details yet. Please contact the association to pay.',
              style: MmcUi.t(13, color: MmcUi.amber),
            ),
          ),
          SizedBox(height: 12.h),
        ],
        if (unpaid.length > 1) ...[
          MmcCard(
            color: MmcUi.dark,
            borderColor: MmcUi.dark,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total due',
                        style: MmcUi.t(13, color: Colors.white70),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        mmcStr(summary['formatted_total_due']),
                        style: MmcUi.t(
                          24,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${unpaid.length} bills',
                  style: MmcUi.t(14, color: Colors.white70),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
        ],
        if (unpaid.isEmpty)
          MmcCard(
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: MmcUi.green,
                  size: 26.sp,
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    all.isEmpty
                        ? 'No MMC bill yet.'
                        : 'All MMC bills are paid. Thank you!',
                    style: MmcUi.t(15),
                  ),
                ),
              ],
            ),
          )
        else
          ...unpaid.map(
            (b) => Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: _dueCard(b),
            ),
          ),
        if (mmcStr(d['rules_text']).isNotEmpty) ...[
          SizedBox(height: 4.h),
          Text(mmcStr(d['rules_text']), style: MmcUi.t(12, color: MmcUi.muted)),
        ],
        if (previous.isNotEmpty) ...[
          SizedBox(height: 18.h),
          MmcCard(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 6.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Previous bills',
                  style: MmcUi.t(16, weight: FontWeight.w700),
                ),
                SizedBox(height: 6.h),
                ...previous.map(_prevRow),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _dueCard(Map<String, dynamic> b) {
    final display = mmcStr(b['display_status']);
    final underVerification = display == 'under_verification';
    final canPay = mmcBool(b['can_pay']);
    final last = mmcMap(b['last_submission']);
    final fineNote = mmcStr(b['fine_note']);
    final partial = mmcBool(b['is_partial']);
    return MmcCard(
      borderColor: MmcUi.gold,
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
                statusKey: display,
                label: mmcStr(b['display_status_label']),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            mmcStr(b['formatted_balance']),
            style: MmcUi.t(30, weight: FontWeight.w700),
          ),
          if (partial)
            Text(
              'Paid ${mmcStr(b['formatted_paid_amount'])} of ${mmcStr(b['formatted_amount'])}',
              style: MmcUi.t(13, color: MmcUi.muted),
            ),
          SizedBox(height: 4.h),
          Text(
            '${mmcStr(b['month_year'])} · Due ${mmcStr(b['due_date'])}',
            style: MmcUi.t(14, color: MmcUi.muted),
          ),
          Text(
            'Unit ${mmcStr(b['unit_number'])}${mmcStr(b['complex_name']).isNotEmpty ? ' · ${mmcStr(b['complex_name'])}' : ''}',
            style: MmcUi.t(14, color: MmcUi.muted),
          ),
          if (mmcNum(b['fine_amount']) > 0)
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Text(
                'Includes late fine ${mmcStr(b['formatted_fine_amount'])}',
                style: MmcUi.t(13, color: MmcUi.red),
              ),
            ),
          if (fineNote.isNotEmpty && mmcNum(b['fine_amount']) <= 0)
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Text(fineNote, style: MmcUi.t(12, color: MmcUi.amber)),
            ),
          // Owner + Tenant (19 Dec 2026): bill kisi aur (tenant) ke naam - owner sirf dekhta hai
          if (mmcStr(b['pay_note']).isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Text(
                mmcStr(b['pay_note']),
                style: MmcUi.t(12.5, color: MmcUi.muted),
              ),
            ),
          if (display == 'rejected' && mmcStr(last['reject_reason']).isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 8.h),
              child: Text(
                'Rejected: ${mmcStr(last['reject_reason'])}',
                style: MmcUi.t(13, color: MmcUi.red),
              ),
            ),
          SizedBox(height: 14.h),
          if (underVerification)
            MmcPrimaryButton(
              label: 'View payment status',
              outlined: true,
              icon: Icons.hourglass_top_rounded,
              onPressed: () => _openBill(b),
            )
          else
            MmcPrimaryButton(
              label: display == 'rejected' ? 'Pay / Submit again' : 'Pay Now',
              icon: Icons.qr_code_2_rounded,
              onPressed: canPay ? () => _openBill(b) : null,
            ),
        ],
      ),
    );
  }

  Widget _prevRow(Map<String, dynamic> b) {
    return InkWell(
      onTap: () => _openBill(b),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mmcStr(b['month_year']),
                    style: MmcUi.t(15, weight: FontWeight.w600),
                  ),
                  Text(
                    mmcStr(b['bill_no']),
                    style: MmcUi.t(12, color: MmcUi.muted),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  mmcStr(b['formatted_amount']),
                  style: MmcUi.t(15, weight: FontWeight.w700),
                ),
                SizedBox(height: 4.h),
                MmcStatusChip(
                  statusKey: mmcStr(b['display_status']),
                  label: mmcStr(b['display_status_label']),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
