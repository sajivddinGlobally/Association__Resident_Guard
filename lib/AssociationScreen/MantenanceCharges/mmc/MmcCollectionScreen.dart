// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'package:property_association_or_resident/Core/Constant/appColor.dart';

// import '../DefaulterList.dart';
// import 'MmcUnitDetailScreen.dart';
// import 'MmcUnitsScreen.dart';
// import 'mmc_ui.dart';

// /// MMC Collection - poori society ka hisaab EK jagah:
// /// is mahine kitna bill / kitna aaya, total Outstanding (is mahine + pichhle),
// /// har status mein kitne flat, Online vs Cash, pichhle 6 mahine, haal ki payments.
// class MmcCollectionScreen extends ConsumerStatefulWidget {
//   const MmcCollectionScreen({super.key});

//   @override
//   ConsumerState<MmcCollectionScreen> createState() =>
//       _MmcCollectionScreenState();
// }

// class _MmcCollectionScreenState extends ConsumerState<MmcCollectionScreen> {
//   /// "" = sabse naya mahina (backend tay karta hai)
//   String _month = "";

//   /// Mahina badalte waqt purana data dikhta rahe (screen khaali na ho)
//   Map<String, dynamic>? _last;

//   Future<void> _refresh() async {
//     ref.invalidate(mmcCollectionProvider(_month));
//     await ref.read(mmcCollectionProvider(_month).future);
//   }

//   void _openUnits(String filter, String month) {
//     Navigator.push(
//       context,
//       CupertinoPageRoute(
//         builder: (_) => MmcUnitsScreen(month: month, initialFilter: filter),
//       ),
//     ).then((_) => ref.invalidate(mmcCollectionProvider(_month)));
//   }

//   void _openUnit(int? propertyId) {
//     if (propertyId == null) return;
//     Navigator.push(
//       context,
//       CupertinoPageRoute(
//         builder: (_) => MmcUnitDetailScreen(propertyId: propertyId),
//       ),
//     ).then((_) => ref.invalidate(mmcCollectionProvider(_month)));
//   }

//   @override
//   Widget build(BuildContext context) {
//     final async = ref.watch(mmcCollectionProvider(_month));
//     final fresh = async.valueOrNull;
//     if (fresh != null) _last = fresh;
//     final data = fresh ?? (async.isLoading ? _last : null);

//     return Scaffold(
//       backgroundColor: AppColors.background,
//       body: RefreshIndicator(
//         color: MmcColors.dark,
//         onRefresh: _refresh,
//         child: ListView(
//           padding: EdgeInsets.zero,
//           physics: const AlwaysScrollableScrollPhysics(),
//           children: [
//             _header(data ?? _last, showStats: data != null),
//             if (data != null && fresh == null)
//               const LinearProgressIndicator(
//                 minHeight: 2,
//                 color: MmcColors.gold,
//                 backgroundColor: Colors.transparent,
//               ),
//             if (data == null && async.isLoading)
//               const MmcStateView(loading: true)
//             else if (data == null && async.hasError)
//               MmcStateView(
//                 error: mmcErrorText(async.error!),
//                 onRetry: () => ref.invalidate(mmcCollectionProvider(_month)),
//               )
//             else if (data != null)
//               Padding(
//                 padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 28.h),
//                 child: Column(
//                   children: [
//                     _outstandingCard(data),
//                     SizedBox(height: 16.h),
//                     _flatsCard(data),
//                     SizedBox(height: 16.h),
//                     _modesCard(data),
//                     SizedBox(height: 16.h),
//                     _trendCard(data),
//                     SizedBox(height: 16.h),
//                     _recentCard(data),
//                     SizedBox(height: 6.h),
//                     // Purani Defaulters list (Admin ke mark kiye defaulters bhi) - flow wahi
//                     TextButton.icon(
//                       onPressed: () =>
//                           Navigator.push(
//                             context,
//                             CupertinoPageRoute(
//                               builder: (_) => const DefaulterList(),
//                             ),
//                           ).then(
//                             (_) =>
//                                 ref.invalidate(mmcCollectionProvider(_month)),
//                           ),
//                       icon: Icon(
//                         Icons.list_alt_outlined,
//                         size: 18.sp,
//                         color: MmcColors.text,
//                       ),
//                       label: Text(
//                         "Defaulters list",
//                         style: mmcText(14, weight: FontWeight.w600),
//                       ),
//                     ),
//                     SizedBox(height: 4.h),
//                     Text(
//                       mmcStr(data["rules_text"]),
//                       textAlign: TextAlign.center,
//                       style: mmcText(12, color: MmcColors.muted),
//                     ),
//                   ],
//                 ),
//               ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ---------------------------------------------------------------- header
//   Widget _header(Map<String, dynamic>? data, {bool showStats = true}) {
//     final month = mmcMap(data?["month"]);
//     final rate = mmcNum(month["collection_rate"]).clamp(0, 100).toDouble();
//     final months = (data?["available_months"] is List)
//         ? (data!["available_months"] as List).map((e) => e.toString()).toList()
//         : <String>[];
//     final selected = mmcStr(data?["selected_month"]);
//     final monthName = selected.split(" ").first;

//     return Container(
//       padding: EdgeInsets.fromLTRB(
//         20.w,
//         MediaQuery.of(context).padding.top + 14.h,
//         20.w,
//         22.h,
//       ),
//       decoration: BoxDecoration(
//         color: Colors.black,
//         borderRadius: BorderRadius.vertical(bottom: Radius.circular(24.r)),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               const MmcBackButton(),
//               SizedBox(width: 10.w),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       "MMC Collection",
//                       style: mmcText(
//                         20,
//                         weight: FontWeight.w600,
//                         color: Colors.white,
//                       ),
//                     ),
//                     SizedBox(height: 2.h),
//                     Text(
//                       [
//                         mmcStr(data?["complex_name"]),
//                         if (mmcStr(data?["as_of"]).isNotEmpty)
//                           "as of ${mmcStr(data?["as_of"])}",
//                       ].where((e) => e.isNotEmpty).join(" · "),
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: mmcText(13, color: MmcColors.onDarkMuted),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//           if (months.isNotEmpty) ...[
//             SizedBox(height: 16.h),
//             Text("Month", style: mmcText(12, color: MmcColors.onDarkMuted)),
//             SizedBox(height: 6.h),
//             Container(
//               height: 46.h,
//               padding: EdgeInsets.symmetric(horizontal: 14.w),
//               decoration: BoxDecoration(
//                 color: Colors.black,
//                 border: Border.all(color: MmcColors.gold),
//                 borderRadius: BorderRadius.circular(12.r),
//               ),
//               child: DropdownButtonHideUnderline(
//                 child: DropdownButton<String>(
//                   value: months.contains(selected) ? selected : null,
//                   isExpanded: true,
//                   dropdownColor: Colors.black,
//                   iconEnabledColor: MmcColors.gold,
//                   style: mmcText(
//                     15,
//                     weight: FontWeight.w500,
//                     color: Colors.white,
//                   ),
//                   items: months
//                       .map((m) => DropdownMenuItem(value: m, child: Text(m)))
//                       .toList(),
//                   onChanged: (v) {
//                     if (v != null && v != selected) setState(() => _month = v);
//                   },
//                 ),
//               ),
//             ),
//           ],
//           if (data != null && showStats) ...[
//             SizedBox(height: 16.h),
//             Container(
//               width: double.infinity,
//               padding: EdgeInsets.all(18.w),
//               decoration: BoxDecoration(
//                 color: Colors.black,
//                 borderRadius: BorderRadius.circular(16.r),
//                 border: Border.all(color: MmcColors.gold),
//               ),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     "Collected in $monthName",
//                     style: mmcText(13, color: MmcColors.onDarkMuted),
//                   ),
//                   SizedBox(height: 8.h),
//                   Wrap(
//                     crossAxisAlignment: WrapCrossAlignment.end,
//                     spacing: 8.w,
//                     children: [
//                       Text(
//                         mmcStr(month["formatted_collected"], "₹0"),
//                         style: mmcText(
//                           32,
//                           weight: FontWeight.w700,
//                           color: Colors.white,
//                         ),
//                       ),
//                       Padding(
//                         padding: EdgeInsets.only(bottom: 5.h),
//                         child: Text(
//                           "of ${mmcStr(month["formatted_billed"], "₹0")} billed",
//                           style: mmcText(15, color: MmcColors.onDarkMuted),
//                         ),
//                       ),
//                     ],
//                   ),
//                   SizedBox(height: 12.h),
//                   ClipRRect(
//                     borderRadius: BorderRadius.circular(10.r),
//                     child: LinearProgressIndicator(
//                       value: rate / 100,
//                       minHeight: 10.h,
//                       backgroundColor: MmcColors.darkBorder,
//                       valueColor: const AlwaysStoppedAnimation(
//                         MmcColors.greenBar,
//                       ),
//                     ),
//                   ),
//                   SizedBox(height: 10.h),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Text(
//                         "${rate.round()}% collected",
//                         style: mmcText(
//                           13,
//                           weight: FontWeight.w600,
//                           color: const Color(0xFF86EFAC),
//                         ),
//                       ),
//                       Text(
//                         "${mmcStr(month["formatted_outstanding"], "₹0")} outstanding",
//                         style: mmcText(
//                           13,
//                           weight: FontWeight.w600,
//                           color: const Color(0xFFFCD34D),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   // ------------------------------------------------------- outstanding
//   Widget _outstandingCard(Map<String, dynamic> data) {
//     final o = mmcMap(data["outstanding"]);
//     final flats = mmcNum(o["flats"]).toInt();
//     final month = mmcStr(data["selected_month"]);
//     return MmcCard(
//       padding: EdgeInsets.all(18.w),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text("Total Outstanding", style: mmcText(14, color: MmcColors.muted)),
//           SizedBox(height: 4.h),
//           Text(
//             mmcStr(o["formatted_total"], "₹0"),
//             style: mmcText(
//               28,
//               weight: FontWeight.w700,
//               color: mmcNum(o["total"]) > 0 ? const Color(0xFFB45309) : MmcColors.green,
//             ),
//           ),
//           SizedBox(height: 2.h),
//           Text(
//             flats == 0
//                 ? "Every flat has paid"
//                 : "$flats ${flats == 1 ? "flat has" : "flats have"} not paid in full",
//             style: mmcText(13, color: MmcColors.muted),
//           ),
//           SizedBox(height: 14.h),
//           Row(
//             children: [
//               Expanded(
//                 child: _miniBox(
//                   "This month",
//                   mmcStr(o["formatted_this_month"], "₹0"),
//                   MmcColors.amberSoft,
//                   const Color(0xFFB45309),
//                 ),
//               ),
//               SizedBox(width: 10.w),
//               Expanded(
//                 child: _miniBox(
//                   "Previous months",
//                   mmcStr(o["formatted_previous_months"], "₹0"),
//                   MmcColors.redSoft,
//                   MmcColors.red,
//                 ),
//               ),
//             ],
//           ),
//           if (flats > 0) ...[
//             SizedBox(height: 14.h),
//             SizedBox(
//               width: double.infinity,
//               height: 46.h,
//               child: ElevatedButton(
//                 onPressed: () => _openUnits("unpaid", month),
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: Colors.black,
//                   foregroundColor: Colors.white,
//                   elevation: 0,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(12.r),
//                   ),
//                 ),
//                 child: Text(
//                   "See unpaid flats",
//                   style: mmcText(
//                     15,
//                     weight: FontWeight.w600,
//                     color: Colors.white,
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   Widget _miniBox(String label, String value, Color bg, Color fg) {
//     return Container(
//       padding: EdgeInsets.all(12.w),
//       decoration: BoxDecoration(
//         color: bg,
//         borderRadius: BorderRadius.circular(12.r),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(label, style: mmcText(12, color: MmcColors.muted)),
//           SizedBox(height: 4.h),
//           Text(
//             value,
//             style: mmcText(18, weight: FontWeight.w700, color: fg),
//           ),
//         ],
//       ),
//     );
//   }

//   // ------------------------------------------------------- flats by status
//   Widget _flatsCard(Map<String, dynamic> data) {
//     final counts = mmcList(data["status_counts"]);
//     final total = mmcNum(data["total_flats"]).toInt();
//     final month = mmcStr(data["selected_month"]);
//     return MmcCard(
//       padding: EdgeInsets.all(18.w),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Expanded(
//                 child: Text(
//                   "Flats this month",
//                   style: mmcText(16, weight: FontWeight.w600),
//                 ),
//               ),
//               TextButton(
//                 onPressed: () => _openUnits("all", month),
//                 style: TextButton.styleFrom(minimumSize: Size(44.w, 44.h)),
//                 child: Text(
//                   "All $total units →",
//                   style: mmcText(
//                     14,
//                     weight: FontWeight.w600,
//                     color: MmcColors.goldText,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           SizedBox(height: 6.h),
//           GridView.count(
//             crossAxisCount: 2,
//             shrinkWrap: true,
//             physics: const NeverScrollableScrollPhysics(),
//             mainAxisSpacing: 10.h,
//             crossAxisSpacing: 10.w,
//             childAspectRatio: 1.55,
//             children: counts.map((c) {
//               final key = mmcStr(c["key"]);
//               final dot = mmcHex(c["status_dot"], MmcColors.muted);
//               final sub = key == "no_bill"
//                   ? "Not billed"
//                   : (key == "paid"
//                         ? mmcStr(c["formatted_amount"])
//                         : "${mmcStr(c["formatted_amount"])} due");
//               return InkWell(
//                 onTap: () => _openUnits(key, month),
//                 borderRadius: BorderRadius.circular(12.r),
//                 child: Container(
//                   padding: EdgeInsets.all(12.w),
//                   decoration: BoxDecoration(
//                     color: dot.withValues(alpha: 0.08),
//                     borderRadius: BorderRadius.circular(12.r),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Row(
//                         children: [
//                           Container(
//                             width: 10.w,
//                             height: 10.w,
//                             decoration: BoxDecoration(
//                               color: dot,
//                               shape: BoxShape.circle,
//                             ),
//                           ),
//                           SizedBox(width: 8.w),
//                           Expanded(
//                             child: Text(
//                               mmcStr(c["status_label"]),
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis,
//                               style: mmcText(13, weight: FontWeight.w600),
//                             ),
//                           ),
//                         ],
//                       ),
//                       Text(
//                         mmcStr(c["count"], "0"),
//                         style: mmcText(24, weight: FontWeight.w700),
//                       ),
//                       Text(
//                         sub,
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis,
//                         style: mmcText(12, color: MmcColors.muted),
//                       ),
//                     ],
//                   ),
//                 ),
//               );
//             }).toList(),
//           ),
//         ],
//       ),
//     );
//   }

//   // ------------------------------------------------------- online vs offline
//   Widget _modesCard(Map<String, dynamic> data) {
//     final modes = mmcMap(data["modes"]);
//     final on = mmcMap(modes["online"]);
//     final off = mmcMap(modes["offline"]);
//     final onPct = mmcNum(on["percent"]).toDouble().clamp(0, 100);
//     final hasAny = mmcNum(on["amount"]) + mmcNum(off["amount"]) > 0;
//     return MmcCard(
//       padding: EdgeInsets.all(18.w),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             "How it was collected",
//             style: mmcText(16, weight: FontWeight.w600),
//           ),
//           SizedBox(height: 14.h),
//           ClipRRect(
//             borderRadius: BorderRadius.circular(12.r),
//             child: SizedBox(
//               height: 12.h,
//               child: hasAny
//                   ? Row(
//                       children: [
//                         if (onPct > 0)
//                           Expanded(
//                             flex: (onPct * 10).round(),
//                             child: Container(color: MmcColors.online),
//                           ),
//                         if (onPct < 100)
//                           Expanded(
//                             flex: ((100 - onPct) * 10).round(),
//                             child: Container(color: MmcColors.gold),
//                           ),
//                       ],
//                     )
//                   : Container(color: MmcColors.border),
//             ),
//           ),
//           SizedBox(height: 12.h),
//           _modeRow(MmcColors.online, "Online (Razorpay)", on),
//           SizedBox(height: 10.h),
//           _modeRow(MmcColors.gold, "Cash / Bank / Cheque", off),
//         ],
//       ),
//     );
//   }

//   Widget _modeRow(Color c, String label, Map<String, dynamic> m) {
//     final n = mmcNum(m["count"]).toInt();
//     return Row(
//       children: [
//         Container(
//           width: 10.w,
//           height: 10.w,
//           decoration: BoxDecoration(
//             color: c,
//             borderRadius: BorderRadius.circular(3.r),
//           ),
//         ),
//         SizedBox(width: 8.w),
//         Expanded(child: Text(label, style: mmcText(14))),
//         Text(
//           mmcStr(m["formatted_amount"], "₹0"),
//           style: mmcText(14, weight: FontWeight.w600),
//         ),
//         Text(
//           "  · $n ${n == 1 ? "payment" : "payments"}",
//           style: mmcText(13, color: MmcColors.muted),
//         ),
//       ],
//     );
//   }

//   // ------------------------------------------------------- last 6 months
//   Widget _trendCard(Map<String, dynamic> data) {
//     final trend = mmcList(data["trend"]);
//     if (trend.isEmpty) return const SizedBox.shrink();
//     return MmcCard(
//       padding: EdgeInsets.all(18.w),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Expanded(
//                 child: Text(
//                   "Last 6 months",
//                   style: mmcText(16, weight: FontWeight.w600),
//                 ),
//               ),
//               Text("% collected", style: mmcText(12, color: MmcColors.muted)),
//             ],
//           ),
//           SizedBox(height: 14.h),
//           SizedBox(
//             height: 140.h,
//             child: Row(
//               crossAxisAlignment: CrossAxisAlignment.end,
//               children: trend.map((t) {
//                 final has = mmcBool(t["has_bills"]);
//                 final rate = mmcNum(t["rate"]).toDouble().clamp(0, 100);
//                 final sel = mmcBool(t["is_selected"]);
//                 final color = sel
//                     ? MmcColors.gold
//                     : (rate >= 90
//                           ? const Color(0xFF16A34A)
//                           : const Color(0xFFF59E0B));
//                 return Expanded(
//                   child: Padding(
//                     padding: EdgeInsets.symmetric(horizontal: 4.w),
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.end,
//                       children: [
//                         Text(
//                           has ? "${rate.round()}%" : "—",
//                           style: mmcText(12, weight: FontWeight.w600),
//                         ),
//                         SizedBox(height: 4.h),
//                         Container(
//                           height: has
//                               ? (rate * 0.9).h.clamp(3.h, 90.h).toDouble()
//                               : 3.h,
//                           decoration: BoxDecoration(
//                             color: has ? color : MmcColors.border,
//                             borderRadius: BorderRadius.vertical(
//                               top: Radius.circular(6.r),
//                             ),
//                           ),
//                         ),
//                         SizedBox(height: 6.h),
//                         Text(
//                           mmcStr(t["short"]),
//                           style: mmcText(12, color: MmcColors.muted),
//                         ),
//                       ],
//                     ),
//                   ),
//                 );
//               }).toList(),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ------------------------------------------------------- recent payments
//   Widget _recentCard(Map<String, dynamic> data) {
//     final recent = mmcList(data["recent_payments"]);
//     return MmcCard(
//       padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 6.h),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text("Recent payments", style: mmcText(16, weight: FontWeight.w600)),
//           SizedBox(height: 6.h),
//           if (recent.isEmpty)
//             Padding(
//               padding: EdgeInsets.symmetric(vertical: 14.h),
//               child: Text(
//                 "No payments yet.",
//                 style: mmcText(14, color: MmcColors.muted),
//               ),
//             ),
//           ...recent.map((r) {
//             final pid = mmcInt(r["property_id"]);
//             return InkWell(
//               onTap: pid == null ? null : () => _openUnit(pid),
//               child: Container(
//                 padding: EdgeInsets.symmetric(vertical: 12.h),
//                 decoration: const BoxDecoration(
//                   border: Border(top: BorderSide(color: MmcColors.divider)),
//                 ),
//                 child: Row(
//                   children: [
//                     Container(
//                       width: 52.w,
//                       height: 40.w,
//                       alignment: Alignment.center,
//                       decoration: BoxDecoration(
//                         color: MmcColors.chip,
//                         borderRadius: BorderRadius.circular(10.r),
//                       ),
//                       child: Text(
//                         mmcStr(r["unit_number"], "—"),
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis,
//                         style: mmcText(12, weight: FontWeight.w700),
//                       ),
//                     ),
//                     SizedBox(width: 12.w),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             mmcStr(r["name"], "—"),
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                             style: mmcText(14, weight: FontWeight.w600),
//                           ),
//                           SizedBox(height: 2.h),
//                           Text(
//                             [
//                               mmcStr(r["paid_on"]),
//                               "${mmcStr(r["month_year"])}${mmcBool(r["is_part"]) ? " (part)" : ""}",
//                             ].where((e) => e.isNotEmpty).join(" · "),
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                             style: mmcText(12, color: MmcColors.muted),
//                           ),
//                         ],
//                       ),
//                     ),
//                     SizedBox(width: 8.w),
//                     Column(
//                       crossAxisAlignment: CrossAxisAlignment.end,
//                       children: [
//                         Text(
//                           mmcStr(r["formatted_amount"]),
//                           style: mmcText(
//                             15,
//                             weight: FontWeight.w700,
//                             color: MmcColors.green,
//                           ),
//                         ),
//                         SizedBox(height: 4.h),
//                         MmcModeTag(
//                           mode: mmcStr(r["mode"], "Cash"),
//                           online: mmcBool(r["is_online"]),
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
//             );
//           }),
//         ],
//       ),
//     );
//   }
// }

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:property_association_or_resident/Core/Constant/appColor.dart';

import 'MmcUnitDetailScreen.dart';
import 'MmcUnitsScreen.dart';
import 'mmc_ui.dart';
import 'mmc_app_mode.dart';
import 'assoc/mmc_assoc_home_screen.dart';

/// MMC Collection - poori society ka hisaab EK jagah:
/// is mahine kitna bill / kitna aaya, total Outstanding (is mahine + pichhle),
/// har status mein kitne flat, Online vs Cash, pichhle 6 mahine, haal ki payments.
class MmcCollectionScreen extends ConsumerStatefulWidget {
  const MmcCollectionScreen({super.key});

  @override
  ConsumerState<MmcCollectionScreen> createState() =>
      _MmcCollectionScreenState();
}

class _MmcCollectionScreenState extends ConsumerState<MmcCollectionScreen> {
  /// "" = sabse naya mahina (backend tay karta hai)
  String _month = "";

  /// Mahina badalte waqt purana data dikhta rahe (screen khaali na ho)
  Map<String, dynamic>? _last;

  Future<void> _refresh() async {
    ref.invalidate(mmcCollectionProvider(_month));
    await ref.read(mmcCollectionProvider(_month).future);
  }

  void _openUnits(String filter, String month) {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (_) => MmcUnitsScreen(month: month, initialFilter: filter),
      ),
    ).then((_) => ref.invalidate(mmcCollectionProvider(_month)));
  }

  void _openUnit(int? propertyId) {
    if (propertyId == null) return;
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (_) => MmcUnitDetailScreen(propertyId: propertyId),
      ),
    ).then((_) => ref.invalidate(mmcCollectionProvider(_month)));
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(mmcCollectionProvider(_month));
    final fresh = async.valueOrNull;
    if (fresh != null) _last = fresh;
    final data = fresh ?? (async.isLoading ? _last : null);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: MmcColors.dark,
        onRefresh: _refresh,
        child: ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _header(data ?? _last, showStats: data != null),
            if (data != null && fresh == null)
              const LinearProgressIndicator(
                minHeight: 2,
                color: MmcColors.gold,
                backgroundColor: Colors.transparent,
              ),
            if (data == null && async.isLoading)
              const MmcStateView(loading: true)
            else if (data == null && async.hasError)
              MmcStateView(
                error: mmcErrorText(async.error!),
                onRetry: () => ref.invalidate(mmcCollectionProvider(_month)),
              )
            else if (data != null)
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 28.h),
                child: Column(
                  children: [
                    _outstandingCard(data),
                    SizedBox(height: 16.h),
                    _flatsCard(data),
                    SizedBox(height: 16.h),
                    _modesCard(data),
                    SizedBox(height: 16.h),
                    _trendCard(data),
                    SizedBox(height: 16.h),
                    _recentCard(data),
                    SizedBox(height: 6.h),
                    // MMC Association billing: payments / receipts sirf dekhna (verify website par)
                    SizedBox(
                      width: double.infinity,
                      height: 48.h,
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            Navigator.push(
                              context,
                              CupertinoPageRoute(
                                builder: (_) => const MmcAssocHomeScreen(
                                  initialTab: MmcAssocTab.verification,
                                ),
                              ),
                            ).then(
                              (_) =>
                                  ref.invalidate(mmcCollectionProvider(_month)),
                            ),
                        icon: Icon(
                          Icons.receipt_long_outlined,
                          size: 18.sp,
                          color: Colors.white,
                        ),
                        label: Text(
                          "Payments & Receipts",
                          style: mmcText(
                            14,
                            weight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MmcColors.dark,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      kMmcWebsiteNote,
                      textAlign: TextAlign.center,
                      style: mmcText(12, color: MmcColors.amber),
                    ),
                    SizedBox(height: 6.h),
                    // Defaulters list -> nayi MMC screen (Defaulter filter) - purani design nahi
                    TextButton.icon(
                      onPressed: () =>
                          Navigator.push(
                            context,
                            CupertinoPageRoute(
                              builder: (_) => const MmcAssocHomeScreen(
                                initialStatus: 'defaulter',
                              ),
                            ),
                          ).then(
                            (_) =>
                                ref.invalidate(mmcCollectionProvider(_month)),
                          ),
                      icon: Icon(
                        Icons.list_alt_outlined,
                        size: 18.sp,
                        color: MmcColors.text,
                      ),
                      label: Text(
                        "Defaulters list",
                        style: mmcText(14, weight: FontWeight.w600),
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      mmcStr(data["rules_text"]),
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
  Widget _header(Map<String, dynamic>? data, {bool showStats = true}) {
    final month = mmcMap(data?["month"]);
    final rate = mmcNum(month["collection_rate"]).clamp(0, 100).toDouble();
    final months = (data?["available_months"] is List)
        ? (data!["available_months"] as List).map((e) => e.toString()).toList()
        : <String>[];
    final selected = mmcStr(data?["selected_month"]);
    final monthName = selected.split(" ").first;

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
                      "MMC Collection",
                      style: mmcText(
                        20,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      [
                        mmcStr(data?["complex_name"]),
                        if (mmcStr(data?["as_of"]).isNotEmpty)
                          "as of ${mmcStr(data?["as_of"])}",
                      ].where((e) => e.isNotEmpty).join(" · "),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: mmcText(13, color: MmcColors.onDarkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (months.isNotEmpty) ...[
            SizedBox(height: 16.h),
            Text("Month", style: mmcText(12, color: MmcColors.onDarkMuted)),
            SizedBox(height: 6.h),
            Container(
              height: 46.h,
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              decoration: BoxDecoration(
                color: Colors.black,
                border: Border.all(color: MmcColors.gold),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: months.contains(selected) ? selected : null,
                  isExpanded: true,
                  dropdownColor: Colors.black,
                  iconEnabledColor: MmcColors.gold,
                  style: mmcText(
                    15,
                    weight: FontWeight.w500,
                    color: Colors.white,
                  ),
                  items: months
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null && v != selected) setState(() => _month = v);
                  },
                ),
              ),
            ),
          ],
          if (data != null && showStats) ...[
            SizedBox(height: 16.h),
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
                    "Collected in $monthName",
                    style: mmcText(13, color: MmcColors.onDarkMuted),
                  ),
                  SizedBox(height: 8.h),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 8.w,
                    children: [
                      Text(
                        mmcStr(month["formatted_collected"], "₹0"),
                        style: mmcText(
                          32,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(bottom: 5.h),
                        child: Text(
                          "of ${mmcStr(month["formatted_billed"], "₹0")} billed",
                          style: mmcText(15, color: MmcColors.onDarkMuted),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10.r),
                    child: LinearProgressIndicator(
                      value: rate / 100,
                      minHeight: 10.h,
                      backgroundColor: MmcColors.darkBorder,
                      valueColor: const AlwaysStoppedAnimation(
                        MmcColors.greenBar,
                      ),
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "${rate.round()}% collected",
                        style: mmcText(
                          13,
                          weight: FontWeight.w600,
                          color: const Color(0xFF86EFAC),
                        ),
                      ),
                      Text(
                        "${mmcStr(month["formatted_outstanding"], "₹0")} outstanding",
                        style: mmcText(
                          13,
                          weight: FontWeight.w600,
                          color: const Color(0xFFFCD34D),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ------------------------------------------------------- outstanding
  Widget _outstandingCard(Map<String, dynamic> data) {
    final o = mmcMap(data["outstanding"]);
    final flats = mmcNum(o["flats"]).toInt();
    final month = mmcStr(data["selected_month"]);
    return MmcCard(
      padding: EdgeInsets.all(18.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Total Outstanding", style: mmcText(14, color: MmcColors.muted)),
          SizedBox(height: 4.h),
          Text(
            mmcStr(o["formatted_total"], "₹0"),
            style: mmcText(
              28,
              weight: FontWeight.w700,
              color: mmcNum(o["total"]) > 0
                  ? const Color(0xFFB45309)
                  : MmcColors.green,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            flats == 0
                ? "Every flat has paid"
                : "$flats ${flats == 1 ? "flat has" : "flats have"} not paid in full",
            style: mmcText(13, color: MmcColors.muted),
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              Expanded(
                child: _miniBox(
                  "This month",
                  mmcStr(o["formatted_this_month"], "₹0"),
                  MmcColors.amberSoft,
                  const Color(0xFFB45309),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _miniBox(
                  "Previous months",
                  mmcStr(o["formatted_previous_months"], "₹0"),
                  MmcColors.redSoft,
                  MmcColors.red,
                ),
              ),
            ],
          ),
          if (flats > 0) ...[
            SizedBox(height: 14.h),
            SizedBox(
              width: double.infinity,
              height: 46.h,
              child: ElevatedButton(
                onPressed: () => _openUnits("unpaid", month),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: Text(
                  "See unpaid flats",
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
      ),
    );
  }

  Widget _miniBox(String label, String value, Color bg, Color fg) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: mmcText(12, color: MmcColors.muted)),
          SizedBox(height: 4.h),
          Text(
            value,
            style: mmcText(18, weight: FontWeight.w700, color: fg),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------- flats by status
  Widget _flatsCard(Map<String, dynamic> data) {
    final counts = mmcList(data["status_counts"]);
    final total = mmcNum(data["total_flats"]).toInt();
    final month = mmcStr(data["selected_month"]);
    return MmcCard(
      padding: EdgeInsets.all(18.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Flats this month",
                  style: mmcText(16, weight: FontWeight.w600),
                ),
              ),
              TextButton(
                onPressed: () => _openUnits("all", month),
                style: TextButton.styleFrom(minimumSize: Size(44.w, 44.h)),
                child: Text(
                  "All $total units →",
                  style: mmcText(
                    14,
                    weight: FontWeight.w600,
                    color: MmcColors.goldText,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10.h,
            crossAxisSpacing: 10.w,
            childAspectRatio: 1.55,
            children: counts.map((c) {
              final key = mmcStr(c["key"]);
              final dot = mmcHex(c["status_dot"], MmcColors.muted);
              final sub = key == "no_bill"
                  ? "Not billed"
                  : (key == "paid"
                        ? mmcStr(c["formatted_amount"])
                        : "${mmcStr(c["formatted_amount"])} due");
              return InkWell(
                onTap: () => _openUnits(key, month),
                borderRadius: BorderRadius.circular(12.r),
                child: Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: dot.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10.w,
                            height: 10.w,
                            decoration: BoxDecoration(
                              color: dot,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              mmcStr(c["status_label"]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: mmcText(13, weight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        mmcStr(c["count"], "0"),
                        style: mmcText(24, weight: FontWeight.w700),
                      ),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: mmcText(12, color: MmcColors.muted),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------- online vs offline
  Widget _modesCard(Map<String, dynamic> data) {
    final modes = mmcMap(data["modes"]);
    final on = mmcMap(modes["online"]);
    final off = mmcMap(modes["offline"]);
    final onPct = mmcNum(on["percent"]).toDouble().clamp(0, 100);
    final hasAny = mmcNum(on["amount"]) + mmcNum(off["amount"]) > 0;
    return MmcCard(
      padding: EdgeInsets.all(18.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "How it was collected",
            style: mmcText(16, weight: FontWeight.w600),
          ),
          SizedBox(height: 14.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: SizedBox(
              height: 12.h,
              child: hasAny
                  ? Row(
                      children: [
                        if (onPct > 0)
                          Expanded(
                            flex: (onPct * 10).round(),
                            child: Container(color: MmcColors.online),
                          ),
                        if (onPct < 100)
                          Expanded(
                            flex: ((100 - onPct) * 10).round(),
                            child: Container(color: MmcColors.gold),
                          ),
                      ],
                    )
                  : Container(color: MmcColors.border),
            ),
          ),
          SizedBox(height: 12.h),
          _modeRow(MmcColors.online, "Online (Razorpay)", on),
          SizedBox(height: 10.h),
          _modeRow(MmcColors.gold, "Cash / Bank / Cheque", off),
        ],
      ),
    );
  }

  Widget _modeRow(Color c, String label, Map<String, dynamic> m) {
    final n = mmcNum(m["count"]).toInt();
    return Row(
      children: [
        Container(
          width: 10.w,
          height: 10.w,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(3.r),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(child: Text(label, style: mmcText(14))),
        Text(
          mmcStr(m["formatted_amount"], "₹0"),
          style: mmcText(14, weight: FontWeight.w600),
        ),
        Text(
          "  · $n ${n == 1 ? "payment" : "payments"}",
          style: mmcText(13, color: MmcColors.muted),
        ),
      ],
    );
  }

  // ------------------------------------------------------- last 6 months
  Widget _trendCard(Map<String, dynamic> data) {
    final trend = mmcList(data["trend"]);
    if (trend.isEmpty) return const SizedBox.shrink();
    return MmcCard(
      padding: EdgeInsets.all(18.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Last 6 months",
                  style: mmcText(16, weight: FontWeight.w600),
                ),
              ),
              Text("% collected", style: mmcText(12, color: MmcColors.muted)),
            ],
          ),
          SizedBox(height: 14.h),
          SizedBox(
            height: 140.h,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: trend.map((t) {
                final has = mmcBool(t["has_bills"]);
                final rate = mmcNum(t["rate"]).toDouble().clamp(0, 100);
                final sel = mmcBool(t["is_selected"]);
                final color = sel
                    ? MmcColors.gold
                    : (rate >= 90
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFF59E0B));
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          has ? "${rate.round()}%" : "—",
                          style: mmcText(12, weight: FontWeight.w600),
                        ),
                        SizedBox(height: 4.h),
                        Container(
                          height: has
                              ? (rate * 0.9).h.clamp(3.h, 90.h).toDouble()
                              : 3.h,
                          decoration: BoxDecoration(
                            color: has ? color : MmcColors.border,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(6.r),
                            ),
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          mmcStr(t["short"]),
                          style: mmcText(12, color: MmcColors.muted),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------- recent payments
  Widget _recentCard(Map<String, dynamic> data) {
    final recent = mmcList(data["recent_payments"]);
    return MmcCard(
      padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 6.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Recent payments", style: mmcText(16, weight: FontWeight.w600)),
          SizedBox(height: 6.h),
          if (recent.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 14.h),
              child: Text(
                "No payments yet.",
                style: mmcText(14, color: MmcColors.muted),
              ),
            ),
          ...recent.map((r) {
            final pid = mmcInt(r["property_id"]);
            return InkWell(
              onTap: pid == null ? null : () => _openUnit(pid),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 12.h),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: MmcColors.divider)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52.w,
                      height: 40.w,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: MmcColors.chip,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Text(
                        mmcStr(r["unit_number"], "—"),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: mmcText(12, weight: FontWeight.w700),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mmcStr(r["name"], "—"),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: mmcText(14, weight: FontWeight.w600),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            [
                              mmcStr(r["paid_on"]),
                              "${mmcStr(r["month_year"])}${mmcBool(r["is_part"]) ? " (part)" : ""}",
                            ].where((e) => e.isNotEmpty).join(" · "),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: mmcText(12, color: MmcColors.muted),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          mmcStr(r["formatted_amount"]),
                          style: mmcText(
                            15,
                            weight: FontWeight.w700,
                            color: MmcColors.green,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        MmcModeTag(
                          mode: mmcStr(r["mode"], "Cash"),
                          online: mmcBool(r["is_online"]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
