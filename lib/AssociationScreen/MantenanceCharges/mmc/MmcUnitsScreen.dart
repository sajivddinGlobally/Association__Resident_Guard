import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'MmcUnitDetailScreen.dart';
import 'mmc_ui.dart';

/// All Units - society ke SAARE flats (paid wale bhi, khaali / bina bill wale bhi).
/// Har flat par ek hi status + ek hi amount. Flat par tap = sirf us flat ki detail.
class MmcUnitsScreen extends ConsumerStatefulWidget {
  /// "" = sabse naya mahina
  final String month;

  /// all / unpaid / paid / outstanding / overdue / defaulter / no_bill
  final String initialFilter;

  const MmcUnitsScreen({
    super.key,
    this.month = "",
    this.initialFilter = "all",
  });

  @override
  ConsumerState<MmcUnitsScreen> createState() => _MmcUnitsScreenState();
}

class _MmcUnitsScreenState extends ConsumerState<MmcUnitsScreen> {
  static const _filters = <List<String>>[
    ["all", "All"],
    ["unpaid", "Unpaid"],
    ["paid", "Paid"],
    ["outstanding", "Outstanding"],
    ["overdue", "Overdue"],
    ["defaulter", "Defaulter"],
    ["no_bill", "No bill"],
  ];
  static const _unpaidKeys = {"outstanding", "overdue", "defaulter"};

  late String _filter;
  String _search = "";
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filter = _filters.any((f) => f[0] == widget.initialFilter)
        ? widget.initialFilter
        : "all";
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _match(Map<String, dynamic> u, String key) {
    final st = mmcStr(u["status"]);
    if (key == "all") return true;
    if (key == "unpaid") return _unpaidKeys.contains(st);
    return st == key;
  }

  Future<void> _refresh() async {
    ref.invalidate(mmcCollectionProvider(widget.month));
    await ref.read(mmcCollectionProvider(widget.month).future);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(mmcCollectionProvider(widget.month));
    final data = async.valueOrNull;
    final units = mmcList(data?["units"]);
    final q = _search.trim().toLowerCase();
    final list = units.where((u) {
      if (!_match(u, _filter)) return false;
      if (q.isEmpty) return true;
      return mmcStr(u["unit_number"]).toLowerCase().contains(q) ||
          mmcStr(u["resident_name"]).toLowerCase().contains(q);
    }).toList();

    final due = list.fold<num>(0, (s, u) => s + mmcNum(u["outstanding"]));
    final paidSum = list.fold<num>(
      0,
      (s, u) => s + mmcNum(mmcMap(u["this_month"])["paid"]),
    );
    String summaryLabel;
    String summaryValue;
    Color summaryColor;
    if (_filter == "paid") {
      summaryLabel = "Collected from these flats";
      summaryValue = mmcMoney(paidSum);
      summaryColor = MmcColors.green;
    } else if (_filter == "no_bill") {
      summaryLabel = "Flats without a bill";
      summaryValue = "${list.length}";
      summaryColor = MmcColors.muted;
    } else {
      summaryLabel = "Outstanding in this list";
      summaryValue = mmcMoney(due);
      summaryColor = due > 0 ? MmcColors.red : MmcColors.green;
    }

    return Scaffold(
      backgroundColor: MmcColors.bg,
      body: RefreshIndicator(
        color: MmcColors.dark,
        onRefresh: _refresh,
        child: ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _header(data, units.length),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
              child: Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: _filters.map((f) {
                  final on = _filter == f[0];
                  final n = units.where((u) => _match(u, f[0])).length;
                  return ChoiceChip(
                    selected: on,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _filter = f[0]),
                    backgroundColor: Colors.white,
                    selectedColor: MmcColors.dark,
                    side: BorderSide(
                      color: on ? MmcColors.dark : const Color(0xFFD9D4C5),
                    ),
                    shape: const StadiumBorder(),
                    padding: EdgeInsets.symmetric(
                      horizontal: 6.w,
                      vertical: 6.h,
                    ),
                    label: Text(
                      "${f[1]}  $n",
                      style: mmcText(
                        14,
                        weight: FontWeight.w600,
                        color: on ? Colors.white : const Color(0xFF292832),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (data == null && async.isLoading)
              const MmcStateView(loading: true)
            else if (data == null && async.hasError)
              MmcStateView(
                error: mmcErrorText(async.error!),
                onRetry: () =>
                    ref.invalidate(mmcCollectionProvider(widget.month)),
              )
            else ...[
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
                child: MmcCard(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          summaryLabel,
                          style: mmcText(14, color: MmcColors.muted),
                        ),
                      ),
                      Text(
                        summaryValue,
                        style: mmcText(
                          17,
                          weight: FontWeight.w700,
                          color: summaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
                child: list.isEmpty
                    ? Padding(
                        padding: EdgeInsets.symmetric(vertical: 32.h),
                        child: Center(
                          child: Text(
                            "No flats in this list.",
                            style: mmcText(14, color: MmcColors.muted),
                          ),
                        ),
                      )
                    : Column(children: list.map(_row).toList()),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header(Map<String, dynamic>? data, int total) {
    final month = mmcStr(data?["selected_month"]);
    return Container(
      padding: EdgeInsets.fromLTRB(
        20.w,
        MediaQuery.of(context).padding.top + 14.h,
        20.w,
        18.h,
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
                      "All Units",
                      style: mmcText(
                        20,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      [
                        if (data != null)
                          "$total ${total == 1 ? "flat" : "flats"}",
                        if (month.isNotEmpty) month,
                      ].join(" · "),
                      style: mmcText(13, color: MmcColors.onDarkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _search = v),
            style: mmcText(15, color: Colors.white),
            cursorColor: MmcColors.gold,
            decoration: InputDecoration(
              hintText: "Search flat or name",
              hintStyle: mmcText(15, color: const Color(0xFF9CA3A0)),
              prefixIcon: Icon(
                Icons.search,
                color: MmcColors.onDarkMuted,
                size: 20.sp,
              ),
              suffixIcon: _search.isEmpty
                  ? null
                  : IconButton(
                      tooltip: "Clear search",
                      icon: Icon(
                        Icons.close,
                        color: MmcColors.onDarkMuted,
                        size: 18.sp,
                      ),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _search = "");
                      },
                    ),
              filled: true,
              fillColor: Colors.black,
              contentPadding: EdgeInsets.symmetric(vertical: 12.h),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFF3A4A41)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: MmcColors.gold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(Map<String, dynamic> u) {
    final pid = mmcInt(u["property_id"]);
    final st = mmcStr(u["status"]);
    final out = mmcNum(u["outstanding"]);
    final dot = mmcHex(u["status_dot"], MmcColors.muted);
    final amountText = out > 0
        ? mmcStr(u["formatted_outstanding"])
        : (st == "paid" ? "Paid" : "—");
    final amountColor = out > 0
        ? (st == "outstanding" ? MmcColors.amber : MmcColors.red)
        : (st == "paid" ? MmcColors.green : MmcColors.muted);

    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(14.r),
          onTap: pid == null
              ? null
              : () =>
                    Navigator.push(
                      context,
                      CupertinoPageRoute(
                        builder: (_) => MmcUnitDetailScreen(propertyId: pid),
                      ),
                    ).then(
                      (_) =>
                          ref.invalidate(mmcCollectionProvider(widget.month)),
                    ),
          child: Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              border: Border.all(color: MmcColors.border),
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Row(
              children: [
                // Flat number + baayein taraf status ka rang (non-uniform border + radius Flutter mein nahi chalta)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10.r),
                  child: Container(
                    width: 58.w,
                    height: 44.w,
                    color: MmcColors.chip,
                    child: Row(
                      children: [
                        Container(width: 4, color: dot),
                        Expanded(
                          child: Text(
                            mmcStr(u["unit_number"], "—"),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: mmcText(13, weight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mmcStr(u["resident_name"], "Vacant"),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: mmcText(15, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        mmcStr(u["line"]),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: mmcText(
                          12,
                          color: MmcColors.muted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    MmcStatusPill(row: u),
                    SizedBox(height: 6.h),
                    Text(
                      amountText,
                      style: mmcText(
                        15,
                        weight: FontWeight.w700,
                        color: amountColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
