import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'mmc_pay_api.dart';
import 'mmc_pay_screen.dart';
import 'mmc_receipt_screen.dart';

/// PAYMENT STATUS (Figma "Payment status - Under verification / Rejected"):
/// Payment submitted -> Under verification -> Approved & receipt  (ya Rejected + reason -> dobara submit)
class MmcPaymentStatusScreen extends StatefulWidget {
  final int submissionId;
  const MmcPaymentStatusScreen({super.key, required this.submissionId});

  @override
  State<MmcPaymentStatusScreen> createState() => _MmcPaymentStatusScreenState();
}

class _MmcPaymentStatusScreenState extends State<MmcPaymentStatusScreen> {
  Map<String, dynamic>? _s;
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
      final d = await MmcPayApi.instance.submission(widget.submissionId);
      if (!mounted) return;
      setState(() => _s = d);
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MmcUi.cream,
      appBar: mmcAppBar(context, 'Payment status'),
      body: _loading && _s == null
          ? const Center(child: CircularProgressIndicator(color: MmcUi.dark))
          : _error != null && _s == null
          ? MmcErrorView(message: _error!, onRetry: _load)
          : RefreshIndicator(
              color: MmcUi.dark,
              onRefresh: _load,
              child: _body(),
            ),
      bottomNavigationBar: _bottom(),
    );
  }

  Widget? _bottom() {
    final s = _s;
    if (s == null) return null;
    final status = mmcStr(s['status']);
    Widget? btn;
    if (status == 'rejected') {
      final billId = mmcInt(s['bill_id']);
      if (billId != null) {
        btn = MmcPrimaryButton(
          label: 'Submit payment details again',
          icon: Icons.refresh_rounded,
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => MmcPayScreen(billId: billId)),
          ),
        );
      }
    } else if (status == 'approved' && mmcMap(s['receipt']).isNotEmpty) {
      btn = MmcPrimaryButton(
        label: 'View receipt',
        icon: Icons.receipt_long_rounded,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MmcReceiptScreen(receipt: mmcMap(s['receipt'])),
          ),
        ),
      );
    }
    if (btn == null) return null;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
        child: btn,
      ),
    );
  }

  Widget _body() {
    final s = _s ?? {};
    final status = mmcStr(s['status']);
    final approved = status == 'approved';
    final rejected = status == 'rejected';
    final approvedLess =
        approved &&
        s['approved_amount'] != null &&
        mmcNum(s['approved_amount']) < mmcNum(s['amount']) - 0.009;

    return ListView(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
      children: [
        MmcCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mmcStr(s['bill_no']),
                      style: MmcUi.t(16, weight: FontWeight.w700),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      '${mmcStr(s['month_year'])} · ${mmcStr(s['formatted_amount'])}',
                      style: MmcUi.t(13, color: MmcUi.muted),
                    ),
                  ],
                ),
              ),
              MmcStatusChip(
                statusKey: status,
                label: mmcStr(s['status_label']),
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),
        MmcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Progress', style: MmcUi.t(15, weight: FontWeight.w700)),
              SizedBox(height: 12.h),
              _step(
                state: _StepState.done,
                title: 'Payment details submitted',
                sub: mmcStr(s['submitted_at']),
                last: false,
              ),
              if (rejected) ...[
                _step(
                  state: _StepState.done,
                  title: 'Reviewed by association',
                  sub: mmcStr(s['reviewed_at']),
                  last: false,
                ),
                _step(
                  state: _StepState.failed,
                  title: 'Payment rejected',
                  sub: 'Please submit the correct details again',
                  last: true,
                ),
              ] else if (approved) ...[
                _step(
                  state: _StepState.done,
                  title: 'Verified by association',
                  sub: mmcStr(s['reviewed_at']),
                  last: false,
                ),
                _step(
                  state: _StepState.done,
                  title: 'Approved & receipt',
                  sub: mmcMap(s['receipt']).isNotEmpty
                      ? 'Receipt ${mmcStr(mmcMap(s['receipt'])['receipt_no'])}'
                      : 'Receipt created',
                  last: true,
                ),
              ] else ...[
                _step(
                  state: _StepState.current,
                  title: 'Under verification',
                  sub: 'Your association is checking the transaction',
                  last: false,
                ),
                _step(
                  state: _StepState.pending,
                  title: 'Approval & receipt',
                  sub: 'You will be notified',
                  last: true,
                ),
              ],
            ],
          ),
        ),
        if (rejected && mmcStr(s['reject_reason']).isNotEmpty) ...[
          SizedBox(height: 12.h),
          MmcCard(
            color: MmcUi.redBg,
            borderColor: const Color(0xFFFCA5A5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reason from association',
                  style: MmcUi.t(14, weight: FontWeight.w700, color: MmcUi.red),
                ),
                SizedBox(height: 6.h),
                Text(
                  mmcStr(s['reject_reason']),
                  style: MmcUi.t(14, color: const Color(0xFF7F1D1D)),
                ),
              ],
            ),
          ),
        ],
        if (approvedLess) ...[
          SizedBox(height: 12.h),
          MmcCard(
            color: MmcUi.amberBg,
            borderColor: MmcUi.amberBg,
            child: Text(
              'You submitted ${mmcStr(s['formatted_amount'])}, but your association received ${mmcStr(s['formatted_approved_amount'])}. '
              'The rest is still pending on the bill.',
              style: MmcUi.t(13, color: MmcUi.amber),
            ),
          ),
        ],
        SizedBox(height: 12.h),
        MmcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Submitted details',
                style: MmcUi.t(15, weight: FontWeight.w700),
              ),
              SizedBox(height: 6.h),
              MmcKv('Amount', mmcStr(s['formatted_amount'])),
              if (approved && s['approved_amount'] != null)
                MmcKv(
                  'Approved amount',
                  mmcStr(s['formatted_approved_amount']),
                  strong: true,
                ),
              MmcKv('Method', mmcStr(s['payment_method'])),
              MmcKv('UTR', mmcStr(s['transaction_id'])),
              MmcKv('Payment date', mmcStr(s['payment_date'])),
            ],
          ),
        ),
      ],
    );
  }

  Widget _step({
    required _StepState state,
    required String title,
    required String sub,
    required bool last,
  }) {
    Color c = const Color(0xFF9CA3AF);
    IconData icon = Icons.circle_outlined;
    switch (state) {
      case _StepState.done:
        c = MmcUi.green;
        icon = Icons.check_rounded;
        break;
      case _StepState.failed:
        c = MmcUi.red;
        icon = Icons.close_rounded;
        break;
      case _StepState.current:
        c = const Color(0xFFB45309);
        icon = Icons.more_horiz_rounded;
        break;
      case _StepState.pending:
        c = const Color(0xFF9CA3AF);
        icon = Icons.circle_outlined;
        break;
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 24.w,
                height: 24.w,
                decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                child: Icon(icon, size: 15.sp, color: Colors.white),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2.w,
                    color: const Color(0xFFE5E7EB),
                    margin: EdgeInsets.symmetric(vertical: 2.h),
                  ),
                ),
            ],
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 16.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: MmcUi.t(
                      14.5,
                      weight: FontWeight.w700,
                      color: state == _StepState.pending
                          ? MmcUi.muted
                          : MmcUi.dark,
                    ),
                  ),
                  if (sub.isNotEmpty)
                    Text(sub, style: MmcUi.t(12.5, color: MmcUi.muted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _StepState { done, current, pending, failed }
