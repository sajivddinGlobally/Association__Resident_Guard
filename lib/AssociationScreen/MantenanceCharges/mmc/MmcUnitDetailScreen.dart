import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:property_association_or_resident/Core/AuthService/AuthServiceProvider.dart';
import 'package:property_association_or_resident/Core/Utils/showMessage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../provider/getDefaulterListProvider.dart';
import '../provider/getOutstandingPendingProvider.dart';
import '../provider/maintananceChargesProvider.dart';
import '../provider/maintenanceChargeStatusProvider.dart';
import 'mmc_ui.dart';
import 'mmc_app_mode.dart';

/// Unit Detail - SIRF is flat ka hisaab (society ka collection yahan nahi):
/// kitna Outstanding, kaun se mahine baaki, saari payments + receipt.
/// Payment / reminder wahi purane APIs (receive-pay / send-reminder, bill id ke saath).
class MmcUnitDetailScreen extends ConsumerStatefulWidget {
  final int propertyId;
  const MmcUnitDetailScreen({super.key, required this.propertyId});

  @override
  ConsumerState<MmcUnitDetailScreen> createState() =>
      _MmcUnitDetailScreenState();
}

class _MmcUnitDetailScreenState extends ConsumerState<MmcUnitDetailScreen> {
  bool _sendingReminder = false;

  void _refreshAll() {
    ref.invalidate(mmcUnitDetailProvider(widget.propertyId));
    ref.invalidate(mmcCollectionProvider);
    // Purani screens / dashboard ke lists bhi turant sahi dikhein
    ref.invalidate(getDefaulterListProvider);
    ref.invalidate(getOutstandingPendingProvider);
    ref.invalidate(maintenanceChargeStatusProvider);
    ref.invalidate(maintenanceChargesProvider);
  }

  Future<void> _openUrl(String url, String failMsg) async {
    if (url.isEmpty) return;
    try {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ok) showErrorSnackBar(failMsg);
    } catch (_) {
      showErrorSnackBar(failMsg);
    }
  }

  Future<void> _sendReminder(int billId) async {
    setState(() => _sendingReminder = true);
    try {
      final res = await ref
          .read(authServiceProvider)
          .sendDefaulterReminder(id: billId.toString());
      var msg = "Payment reminder sent successfully!";
      if (res is Map && res["message"] != null) msg = res["message"].toString();
      showSuccessSnackBar(msg);
    } catch (e) {
      var msg = "Failed to send reminder. Please try again.";
      if (e is DioException && e.response?.data is Map) {
        msg = (e.response?.data["message"] ?? msg).toString();
      }
      showErrorSnackBar(msg);
    } finally {
      if (mounted) setState(() => _sendingReminder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(mmcUnitDetailProvider(widget.propertyId));
    final d = async.valueOrNull;

    return Scaffold(
      backgroundColor: MmcColors.bg,
      body: RefreshIndicator(
        color: MmcColors.dark,
        onRefresh: () async {
          ref.invalidate(mmcUnitDetailProvider(widget.propertyId));
          await ref.read(mmcUnitDetailProvider(widget.propertyId).future);
        },
        child: ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _header(d),
            if (d == null && async.isLoading)
              const MmcStateView(loading: true)
            else if (d == null && async.hasError)
              MmcStateView(
                error: mmcErrorText(async.error!),
                onRetry: () =>
                    ref.invalidate(mmcUnitDetailProvider(widget.propertyId)),
              )
            else if (d != null)
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 28.h),
                child: Column(
                  children: [
                    _residentCard(d),
                    SizedBox(height: 16.h),
                    _unpaidCard(d),
                    SizedBox(height: 16.h),
                    _paymentsCard(d),
                    if (mmcList(d["old_records"]).isNotEmpty) ...[
                      SizedBox(height: 16.h),
                      _oldRecordsCard(d),
                    ],
                    SizedBox(height: 14.h),
                    Text(
                      mmcStr(d["rules_text"]),
                      textAlign: TextAlign.center,
                      style: mmcText(12, color: MmcColors.muted),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- header
  Widget _header(Map<String, dynamic>? d) {
    final out = mmcNum(d?["outstanding"]);
    final reminderId = mmcInt(d?["reminder_bill_id"]);
    final sub = [
      mmcStr(d?["block"]),
      mmcStr(d?["complex_name"]),
    ].where((e) => e.isNotEmpty).join(" · ");

    return Container(
      padding: EdgeInsets.fromLTRB(
        20.w,
        MediaQuery.of(context).padding.top + 14.h,
        20.w,
        22.h,
      ),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24.r)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const MmcBackButton(),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d == null
                          ? "Unit"
                          : "Flat ${mmcStr(d["unit_number"], "—")}",
                      style: mmcText(
                        20,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    if (sub.isNotEmpty) ...[
                      SizedBox(height: 2.h),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: mmcText(13, color: MmcColors.onDarkMuted),
                      ),
                    ],
                  ],
                ),
              ),
              if (d != null) MmcStatusPill(row: d),
            ],
          ),
          if (d != null) ...[
            SizedBox(height: 18.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(18.w),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: MmcColors.gold),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Outstanding",
                    style: mmcText(13, color: MmcColors.onDarkMuted),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    mmcStr(d["formatted_outstanding"], "₹0"),
                    style: mmcText(
                      34,
                      weight: FontWeight.w700,
                      // Outstanding = amber (warning), Overdue / Defaulter = red
                      color: out <= 0
                          ? const Color(0xFF86EFAC)
                          : (mmcStr(d["status"]) == "outstanding"
                                ? const Color(0xFFFCD34D)
                                : const Color(0xFFFCA5A5)),
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    out > 0 ? mmcStr(d["note"]) : "Nothing due for this flat",
                    style: mmcText(14, color: const Color(0xFFE8E5DC)),
                  ),
                ],
              ),
            ),
            // Association app sirf dekhne ke liye (reminder website se)
            if (reminderId != null && !kMmcAppReadOnly) ...[
              SizedBox(height: 14.h),
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: OutlinedButton.icon(
                  onPressed: _sendingReminder
                      ? null
                      : () => _sendReminder(reminderId),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: MmcColors.gold),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  icon: _sendingReminder
                      ? SizedBox(
                          width: 18.w,
                          height: 18.w,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          Icons.notifications_active_outlined,
                          size: 18.sp,
                          color: Colors.white,
                        ),
                  label: Text(
                    "Send Reminder",
                    style: mmcText(
                      15,
                      weight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- resident
  Widget _residentCard(Map<String, dynamic> d) {
    final name = mmcStr(d["resident_name"], "Vacant");
    final phone = mmcStr(d["resident_phone"]);
    final initials = name
        .split(RegExp(r"\s+"))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return MmcCard(
      child: Row(
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: MmcColors.dark,
              shape: BoxShape.circle,
            ),
            child: Text(
              initials.isEmpty ? "—" : initials,
              style: mmcText(
                15,
                weight: FontWeight.w700,
                color: MmcColors.gold,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: mmcText(16, weight: FontWeight.w600)),
                if (phone.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(phone, style: mmcText(13, color: MmcColors.muted)),
                ],
              ],
            ),
          ),
          if (phone.isNotEmpty)
            IconButton(
              tooltip: "Call $name",
              onPressed: () => _openUrl(
                "tel:${phone.replaceAll(RegExp(r"[^0-9+]"), "")}",
                "Unable to open the dialer.",
              ),
              style: IconButton.styleFrom(
                backgroundColor: MmcColors.chip,
                minimumSize: Size(44.w, 44.w),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              icon: Icon(
                Icons.call_outlined,
                color: MmcColors.text,
                size: 20.sp,
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- unpaid months
  Widget _unpaidCard(Map<String, dynamic> d) {
    final bills = mmcList(d["unpaid_bills"]);
    return MmcCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 12.h),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    "Unpaid months",
                    style: mmcText(16, weight: FontWeight.w600),
                  ),
                ),
                Text(
                  mmcStr(d["formatted_outstanding"], "₹0"),
                  style: mmcText(
                    15,
                    weight: FontWeight.w700,
                    color: mmcAmountColor(
                      mmcStr(d["status"]),
                      mmcNum(d["outstanding"]),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (bills.isEmpty)
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: MmcColors.divider)),
              ),
              child: Text(
                "All MMC bills are paid.",
                style: mmcText(14, color: MmcColors.muted),
              ),
            ),
          ...bills.map((b) {
            final partial = mmcBool(b["is_partial"]);
            final dueLine = [
              if (mmcStr(b["due_date"]).isNotEmpty)
                "Due ${mmcStr(b["due_date"])}",
              if (partial)
                "Paid ${mmcStr(b["formatted_paid"])} of ${mmcStr(b["formatted_amount"])}",
              if (mmcNum(b["days_late"]) > 0)
                "${mmcNum(b["days_late"]).toInt()} days late",
            ].join(" · ");
            return Container(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: MmcColors.divider)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mmcStr(b["month_year"], "—"),
                          style: mmcText(15, weight: FontWeight.w600),
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          dueLine,
                          style: mmcText(
                            12,
                            color: MmcColors.muted,
                            height: 1.35,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        MmcStatusPill(row: b),
                      ],
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        mmcStr(b["formatted_balance"]),
                        style: mmcText(16, weight: FontWeight.w700),
                      ),
                      // Association app sirf dekhne ke liye - payment website par record / verify hoti hai
                      if (!kMmcAppReadOnly) ...[
                        SizedBox(height: 8.h),
                        SizedBox(
                          height: 40.h,
                          child: ElevatedButton(
                            onPressed: () => _showReceiveSheet(d, b),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: MmcColors.gold,
                              foregroundColor: MmcColors.dark,
                              elevation: 0,
                              padding: EdgeInsets.symmetric(horizontal: 14.w),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                            ),
                            child: Text(
                              "Receive",
                              style: mmcText(14, weight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- payment history
  Widget _paymentsCard(Map<String, dynamic> d) {
    final pays = mmcList(d["payments"]);
    return MmcCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 12.h),
            child: Text(
              "Payment history",
              style: mmcText(16, weight: FontWeight.w600),
            ),
          ),
          if (pays.isEmpty)
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: MmcColors.divider)),
              ),
              child: Text(
                "No payments yet.",
                style: mmcText(14, color: MmcColors.muted),
              ),
            ),
          ...pays.map((p) {
            final view = mmcStr(p["receipt_url"]);
            final down = mmcStr(p["receipt_download_url"]);
            final sub = [
              if (mmcStr(p["paid_on"]).isNotEmpty)
                "Paid ${mmcStr(p["paid_on"])}",
              if (mmcStr(p["receipt_no"]).isNotEmpty) mmcStr(p["receipt_no"]),
            ].join(" · ");
            return Container(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: MmcColors.divider)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCFCE7),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check,
                      size: 18.sp,
                      color: MmcColors.green,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6.w,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              "${mmcStr(p["month_year"], "—")}${mmcBool(p["is_part"]) ? " (part)" : ""}",
                              style: mmcText(15, weight: FontWeight.w600),
                            ),
                            Text(
                              mmcStr(p["formatted_amount"]),
                              style: mmcText(
                                15,
                                weight: FontWeight.w700,
                                color: MmcColors.green,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4.h),
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 4.h,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            MmcModeTag(
                              mode: mmcStr(p["mode"], "Cash"),
                              online: mmcBool(p["is_online"]),
                            ),
                            if (sub.isNotEmpty)
                              Text(
                                sub,
                                style: mmcText(12, color: MmcColors.muted),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (view.isNotEmpty || down.isNotEmpty)
                    PopupMenuButton<String>(
                      tooltip: "Receipt",
                      onSelected: (v) => _openUrl(
                        v == "view"
                            ? (view.isNotEmpty ? view : down)
                            : (down.isNotEmpty ? down : view),
                        "Unable to open the receipt.",
                      ),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: "view",
                          child: Text("View receipt", style: mmcText(14)),
                        ),
                        PopupMenuItem(
                          value: "download",
                          child: Text("Download receipt", style: mmcText(14)),
                        ),
                      ],
                      child: Container(
                        height: 36.h,
                        padding: EdgeInsets.symmetric(horizontal: 12.w),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFD9D4C5)),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Text(
                          "Receipt",
                          style: mmcText(13, weight: FontWeight.w600),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- old records (Stayo se pehle)
  /// Admin ki diary - sirf jaankari. Outstanding / reminder mein nahi judta.
  Widget _oldRecordsCard(Map<String, dynamic> d) {
    final recs = mmcList(d["old_records"]);
    final total = mmcMap(d["old_records_total"]);
    return MmcCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 4.h),
            child: Text(
              "Old records",
              style: mmcText(16, weight: FontWeight.w600),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
            child: Text(
              mmcStr(
                d["old_records_note"],
                "Record only, not counted in Outstanding",
              ),
              style: mmcText(12, color: MmcColors.muted),
            ),
          ),
          ...recs.map((r) {
            final bal = mmcNum(r["balance"]);
            final sub = [
              "Bill ${mmcStr(r["formatted_bill"])}",
              "Paid ${mmcStr(r["formatted_paid"])}",
              if (mmcStr(r["paid_on"]).isNotEmpty) mmcStr(r["paid_on"]),
              if (mmcStr(r["paid_via"]).isNotEmpty) mmcStr(r["paid_via"]),
            ].join(" · ");
            return Container(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: MmcColors.divider)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mmcStr(r["month_year"], "—"),
                          style: mmcText(15, weight: FontWeight.w600),
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          sub,
                          style: mmcText(
                            12,
                            color: MmcColors.muted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        bal > 0 ? mmcStr(r["formatted_balance"]) : "Paid",
                        style: mmcText(
                          14,
                          weight: FontWeight.w700,
                          color: bal > 0 ? MmcColors.amber : MmcColors.green,
                        ),
                      ),
                      // Poora paid ho to Update Paid nahi (paid kam nahi hota - galti Admin theek karega)
                      if (!kMmcAppReadOnly &&
                          mmcInt(r["id"]) != null &&
                          bal > 0 &&
                          r["can_update"] != false)
                        TextButton(
                          onPressed: () => _showOldPaidSheet(r),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 2.h,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            "Update Paid",
                            style: mmcText(
                              12,
                              weight: FontWeight.w600,
                              color: MmcColors.goldText,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          }),
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: MmcColors.divider)),
            ),
            child: Text(
              "Billed ${mmcStr(total["formatted_bill"], "₹0")} · Paid ${mmcStr(total["formatted_paid"], "₹0")} · Unpaid ${mmcStr(total["formatted_balance"], "₹0")}",
              style: mmcText(
                12,
                weight: FontWeight.w600,
                color: MmcColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- old record: Update Paid
  /// Old record (Stayo se pehle ki diary) ka "Total paid till now". RECORD ONLY -
  /// Outstanding / receipts / resident app kuch nahi badalta.
  void _showOldPaidSheet(Map<String, dynamic> r) {
    final id = mmcInt(r["id"]);
    if (id == null) return;
    final num bill = mmcNum(r["bill_amount"]);
    final num paidNow = mmcNum(r["paid_amount"]);
    final paidCtrl = TextEditingController(
      text: paidNow.toStringAsFixed(paidNow % 1 == 0 ? 0 : 2),
    );
    final noteCtrl = TextEditingController();
    bool submitting = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final entered = num.tryParse(paidCtrl.text.trim());
            final tooMuch = entered != null && entered > bill;
            final tooLess = entered != null && entered < paidNow;
            final balance = entered == null
                ? null
                : (bill - entered < 0 ? 0 : bill - entered);
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 44.w,
                          height: 5.h,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD9D4C5),
                            borderRadius: BorderRadius.circular(5.r),
                          ),
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Text(
                        "Update Paid",
                        style: mmcText(20, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        "Old record · ${mmcStr(r["month_year"])} · Bill ${mmcStr(r["formatted_bill"], mmcMoney(bill))} · Already paid ${mmcStr(r["formatted_paid"], mmcMoney(paidNow))}",
                        style: mmcText(13, color: MmcColors.muted),
                      ),
                      SizedBox(height: 10.h),
                      Text(
                        "Record only. Paid amount can only be increased - contact admin to correct a wrong entry.",
                        style: mmcText(
                          12,
                          color: MmcColors.muted,
                          height: 1.35,
                        ),
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        "Total paid till now",
                        style: mmcText(14, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 8.h),
                      TextField(
                        controller: paidCtrl,
                        enabled: !submitting,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setSheet(() {}),
                        style: mmcText(18, weight: FontWeight.w700),
                        decoration: _inputDecoration(prefix: "₹ "),
                      ),
                      SizedBox(height: 6.h),
                      if (tooMuch)
                        Text(
                          "Paid cannot be more than the bill.",
                          style: mmcText(12, color: MmcColors.red),
                        )
                      else if (tooLess)
                        Text(
                          "Paid cannot be less than already paid ${mmcMoney(paidNow)}.",
                          style: mmcText(12, color: MmcColors.red),
                        )
                      else if (balance != null)
                        Text(
                          balance > 0
                              ? "Balance ${mmcMoney(balance)}"
                              : "Fully paid",
                          style: mmcText(
                            12,
                            color: balance > 0
                                ? MmcColors.amber
                                : MmcColors.green,
                          ),
                        ),
                      SizedBox(height: 16.h),
                      Text(
                        "Note (optional)",
                        style: mmcText(14, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 8.h),
                      TextField(
                        controller: noteCtrl,
                        enabled: !submitting,
                        maxLength: 200,
                        style: mmcText(14),
                        decoration: _inputDecoration(),
                      ),
                      SizedBox(height: 12.h),
                      SizedBox(
                        width: double.infinity,
                        height: 52.h,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MmcColors.dark,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          onPressed: submitting
                              ? null
                              : () async {
                                  final v = num.tryParse(paidCtrl.text.trim());
                                  if (v == null || v < 0) {
                                    showErrorSnackBar(
                                      "Please enter a valid amount",
                                    );
                                    return;
                                  }
                                  if (v > bill) {
                                    showErrorSnackBar(
                                      "Paid cannot be more than the bill ${mmcMoney(bill)}",
                                    );
                                    return;
                                  }
                                  if (v < paidNow) {
                                    showErrorSnackBar(
                                      "Paid amount cannot be reduced. Contact admin if it was entered wrongly.",
                                    );
                                    return;
                                  }
                                  setSheet(() => submitting = true);
                                  try {
                                    final res = await ref
                                        .read(authServiceProvider)
                                        .updateOldRecordPaid(
                                          id: id,
                                          paidAmount: v,
                                          note: noteCtrl.text.trim(),
                                        );
                                    var msg = "Old record updated";
                                    if (res is Map && res["message"] != null)
                                      msg = res["message"].toString();
                                    ref.invalidate(
                                      mmcUnitDetailProvider(widget.propertyId),
                                    );
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    showSuccessSnackBar(msg);
                                  } catch (e) {
                                    setSheet(() => submitting = false);
                                    var msg =
                                        "Could not update the old record. Please try again.";
                                    if (e is DioException &&
                                        e.response?.data is Map) {
                                      msg = (e.response?.data["message"] ?? msg)
                                          .toString();
                                    }
                                    showErrorSnackBar(msg);
                                  }
                                },
                          child: submitting
                              ? SizedBox(
                                  width: 22.w,
                                  height: 22.w,
                                  child: const CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  "Save",
                                  style: mmcText(
                                    16,
                                    weight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      paidCtrl.dispose();
      noteCtrl.dispose();
    });
  }

  // ---------------------------------------------------------------- receive payment
  /// Wahi purana flow: POST /committee/charges/defaulters/{billId}/receive-pay
  /// (amount, paid_via, payment_date, notes). Amount bill ke baaki se zyada nahi; kam = part payment.
  void _showReceiveSheet(Map<String, dynamic> d, Map<String, dynamic> bill) {
    final billId = mmcInt(bill["bill_id"]);
    if (billId == null) return;
    final num balance = mmcNum(bill["balance"]);
    const methods = [
      'UPI (Google Pay)',
      'Cash',
      'Cheque',
      'Bank Transfer',
      'UPI (PhonePe)',
      'UPI (Paytm)',
    ];
    String paidVia = methods.first;
    DateTime payDate = DateTime.now();
    String fmtDate(DateTime t) =>
        "${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}";
    final amountCtrl = TextEditingController(
      text: balance > 0
          ? balance.toStringAsFixed(balance % 1 == 0 ? 0 : 2)
          : "",
    );
    final notesCtrl = TextEditingController(
      text: "Received payment via online transfer",
    );
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final entered = num.tryParse(amountCtrl.text.trim()) ?? 0;
            final isPart = balance > 0 && entered > 0 && entered < balance;
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 44.w,
                          height: 5.h,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD9D4C5),
                            borderRadius: BorderRadius.circular(5.r),
                          ),
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Receive Payment",
                                  style: mmcText(20, weight: FontWeight.w600),
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  "Flat ${mmcStr(d["unit_number"])} · ${mmcStr(bill["month_year"])}",
                                  style: mmcText(13, color: MmcColors.muted),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: "Close",
                            onPressed: submitting
                                ? null
                                : () => Navigator.pop(ctx),
                            icon: Icon(
                              Icons.close,
                              size: 22.sp,
                              color: MmcColors.text,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 14.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 12.h,
                        ),
                        decoration: BoxDecoration(
                          color: mmcStr(bill["status"]) == "outstanding"
                              ? MmcColors.amberSoft
                              : MmcColors.redSoft,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                "Outstanding for ${mmcStr(bill["month_year"])}",
                                style: mmcText(14, color: MmcColors.muted),
                              ),
                            ),
                            Text(
                              mmcMoney(balance),
                              style: mmcText(
                                18,
                                weight: FontWeight.w700,
                                color: mmcAmountColor(
                                  mmcStr(bill["status"]),
                                  balance,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        "Amount received",
                        style: mmcText(14, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 8.h),
                      TextField(
                        controller: amountCtrl,
                        enabled: !submitting,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setSheet(() {}),
                        style: mmcText(18, weight: FontWeight.w700),
                        decoration: _inputDecoration(prefix: "₹ "),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        isPart
                            ? "Part payment: ${mmcMoney(balance - entered)} will stay outstanding."
                            : "Full payment clears ${mmcStr(bill["month_year"])}.",
                        style: mmcText(
                          12,
                          color: isPart ? MmcColors.amber : MmcColors.muted,
                        ),
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        "Paid by",
                        style: mmcText(14, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 8.h),
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 8.h,
                        children: methods.map((m) {
                          final on = paidVia == m;
                          return ChoiceChip(
                            selected: on,
                            showCheckmark: false,
                            onSelected: submitting
                                ? null
                                : (_) => setSheet(() => paidVia = m),
                            backgroundColor: Colors.white,
                            selectedColor: const Color(0xFFFDF6E3),
                            side: BorderSide(
                              color: on
                                  ? MmcColors.gold
                                  : const Color(0xFFD9D4C5),
                              width: on ? 2 : 1,
                            ),
                            shape: const StadiumBorder(),
                            label: Text(
                              m,
                              style: mmcText(
                                13,
                                weight: FontWeight.w600,
                                color: on
                                    ? const Color(0xFF5C4A12)
                                    : const Color(0xFF292832),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        "Payment date",
                        style: mmcText(14, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 8.h),
                      InkWell(
                        onTap: submitting
                            ? null
                            : () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: payDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now(),
                                );
                                if (picked != null)
                                  setSheet(() => payDate = picked);
                              },
                        borderRadius: BorderRadius.circular(12.r),
                        child: InputDecorator(
                          decoration: _inputDecoration(),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  fmtDate(payDate),
                                  style: mmcText(15),
                                ),
                              ),
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 18.sp,
                                color: MmcColors.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        "Note (optional)",
                        style: mmcText(14, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 8.h),
                      TextField(
                        controller: notesCtrl,
                        enabled: !submitting,
                        style: mmcText(14),
                        decoration: _inputDecoration(),
                      ),
                      SizedBox(height: 20.h),
                      SizedBox(
                        width: double.infinity,
                        height: 52.h,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MmcColors.dark,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          onPressed: submitting
                              ? null
                              : () async {
                                  final amt = amountCtrl.text.trim();
                                  final parsed = num.tryParse(amt);
                                  if (parsed == null || parsed <= 0) {
                                    showErrorSnackBar(
                                      "Please enter a valid received amount",
                                    );
                                    return;
                                  }
                                  if (balance > 0 && parsed > balance) {
                                    showErrorSnackBar(
                                      "Amount cannot be more than the outstanding ${mmcMoney(balance)}",
                                    );
                                    return;
                                  }
                                  setSheet(() => submitting = true);
                                  try {
                                    final res = await ref
                                        .read(authServiceProvider)
                                        .receiveDefaulterPay(
                                          id: billId.toString(),
                                          amount: amt,
                                          paidVia: paidVia,
                                          paymentDate: fmtDate(payDate),
                                          notes: notesCtrl.text.trim(),
                                        );
                                    var msg =
                                        "Payment received and recorded successfully";
                                    if (res is Map && res["message"] != null)
                                      msg = res["message"].toString();
                                    _refreshAll();
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    showSuccessSnackBar(msg);
                                  } catch (e) {
                                    setSheet(() => submitting = false);
                                    var msg =
                                        "Failed to record payment. Please try again.";
                                    if (e is DioException &&
                                        e.response?.data is Map) {
                                      msg = (e.response?.data["message"] ?? msg)
                                          .toString();
                                    }
                                    showErrorSnackBar(msg);
                                  }
                                },
                          child: submitting
                              ? SizedBox(
                                  width: 22.w,
                                  height: 22.w,
                                  child: const CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  isPart ? "Save Part Payment" : "Save Payment",
                                  style: mmcText(
                                    16,
                                    weight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      amountCtrl.dispose();
      notesCtrl.dispose();
    });
  }

  InputDecoration _inputDecoration({String? prefix}) {
    return InputDecoration(
      prefixText: prefix,
      prefixStyle: mmcText(18, weight: FontWeight.w700),
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: Color(0xFFC8C8C1)),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: Color(0xFFE6E1D3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: MmcColors.dark, width: 1.5),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
    );
  }
}
