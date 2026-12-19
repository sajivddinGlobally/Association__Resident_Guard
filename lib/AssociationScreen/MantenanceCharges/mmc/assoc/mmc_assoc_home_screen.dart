import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';

import '../mmc_app_mode.dart';
import '../mmcPay/mmc_pay_api.dart';
import 'mmc_assoc_bill_screen.dart';

/// MMC - ASSOCIATION APP (16 Dec 2026, website ke naye MMC design jaisa, SIRF DEKHNA)
///  Tabs (website ke MmcNav jaise): Dashboard · Verification · Receipts · Payment Details · Collection · Old Records
///  Dashboard = 6 cards + MMC bills (month, status chips, search). Bill par tap -> bill detail.
///  Collection = mahine ka collection report (naye design mein, purani screen nahi).
///  Auto refresh: har 30 sec + app wapas khulte hi (chupchap, filter / tab wahi rehta hai).
///  Bill banana / verify / cash entry / reminder / cancel -> sirf website (backend bhi app se nahi hone deta).
/// APIs (GET): /committee/mmc/overview, /bills, /submissions, /receipts, /payment-account, /old-records,
///             /committee/charges/collection
class MmcAssocTab {
  static const dashboard = 'dashboard';
  static const verification = 'verification';
  static const receipts = 'receipts';
  static const payment = 'payment';
  static const collection = 'collection';
  static const oldRecords = 'old_records';
}

class MmcAssocHomeScreen extends StatefulWidget {
  final String initialTab;

  /// Dashboard ke bills ka status filter (jaise 'defaulter' - Defaulters list se)
  final String initialStatus;
  const MmcAssocHomeScreen({
    super.key,
    this.initialTab = MmcAssocTab.dashboard,
    this.initialStatus = 'all',
  });

  @override
  State<MmcAssocHomeScreen> createState() => _MmcAssocHomeScreenState();
}

class _MmcAssocHomeScreenState extends State<MmcAssocHomeScreen> {
  static const _tabs = [
    [MmcAssocTab.dashboard, 'Dashboard'],
    [MmcAssocTab.verification, 'Verification'],
    [MmcAssocTab.receipts, 'Receipts'],
    [MmcAssocTab.payment, 'Payment Details'],
    [MmcAssocTab.collection, 'Collection'],
    [MmcAssocTab.oldRecords, 'Old Records'],
  ];

  late String _tab = widget.initialTab;
  late String _dashStatus = widget.initialStatus;
  Map<String, dynamic>? _overview;
  String? _overviewError;
  bool _overviewLoading = true;
  int _reload = 0;

  /// Har auto-refresh par +1 -> khula hua tab chupchap naya data laata hai
  final ValueNotifier<int> _tick = ValueNotifier<int>(0);
  late final MmcAutoRefresher _auto = MmcAutoRefresher(() {
    if (!mmcIsVisible(context)) return;
    _loadOverview(month: _ovMonth, silent: true);
    _tick.value++;
  });

  String? get _ovMonth {
    final m = mmcStr(_overview?['selected_month']);
    return m.isEmpty ? null : m;
  }

  @override
  void initState() {
    super.initState();
    _loadOverview();
    _auto.start();
  }

  @override
  void dispose() {
    _auto.dispose();
    _tick.dispose();
    super.dispose();
  }

  Future<void> _loadOverview({String? month, bool silent = false}) async {
    if (!silent) {
      setState(() {
        _overviewLoading = true;
        _overviewError = null;
      });
    }
    try {
      final d = await MmcPayApi.instance.committee(
        '/overview',
        month == null ? null : {'month': month},
      );
      if (!mounted) return;
      setState(() => _overview = d);
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _overviewError = e.toString());
    } finally {
      if (mounted && !silent) setState(() => _overviewLoading = false);
    }
  }

  Future<void> _refreshAll() async {
    setState(() => _reload++);
    await _loadOverview(month: _ovMonth);
  }

  void _selectTab(String key) {
    setState(() => _tab = key);
  }

  /// Collection report se status par tap -> Dashboard us filter ke saath
  void _openDashboardWith(String status) {
    setState(() {
      _dashStatus = status;
      _tab = MmcAssocTab.dashboard;
      _reload++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ov = _overview;
    final name = mmcStr(ov?['complex_name']);
    return Scaffold(
      backgroundColor: MmcUi.cream,
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3EEDC),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20.sp,
            color: MmcUi.dark,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monthly Service Charges',
              style: MmcUi.t(18, weight: FontWeight.w700),
            ),
            if (name.isNotEmpty)
              Text(name, style: MmcUi.t(13, color: MmcUi.muted)),
          ],
        ),
      ),
      body: Column(
        children: [
          // Tabs (website jaise)
          Container(
            color: const Color(0xFFF3EEDC),
            height: 52.h,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.fromLTRB(12.w, 6.h, 12.w, 10.h),
              children: _tabs.map((t) {
                final sel = t[0] == _tab;
                return Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8.r),
                    onTap: () => _selectTab(t[0]),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 14.w),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sel ? MmcUi.dark : Colors.white,
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(
                          color: sel ? MmcUi.dark : MmcUi.border,
                        ),
                      ),
                      child: Text(
                        t[1],
                        style: MmcUi.t(
                          13.5,
                          weight: FontWeight.w600,
                          color: sel ? Colors.white : MmcUi.dark,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(child: _tabBody()),
        ],
      ),
    );
  }

  Widget _tabBody() {
    if (_overviewLoading && _overview == null) {
      return const Center(child: CircularProgressIndicator(color: MmcUi.dark));
    }
    if (_overviewError != null && _overview == null) {
      return MmcErrorView(message: _overviewError!, onRetry: _loadOverview);
    }
    final ov = _overview ?? {};
    switch (_tab) {
      case MmcAssocTab.verification:
        return _VerificationTab(key: ValueKey('v$_reload'), tick: _tick);
      case MmcAssocTab.receipts:
        return _ReceiptsTab(key: ValueKey('r$_reload'), tick: _tick);
      case MmcAssocTab.payment:
        return _PaymentDetailsTab(key: ValueKey('p$_reload'), tick: _tick);
      case MmcAssocTab.collection:
        return _CollectionTab(
          key: ValueKey('c$_reload'),
          tick: _tick,
          onStatus: _openDashboardWith,
        );
      case MmcAssocTab.oldRecords:
        return _OldRecordsTab(key: ValueKey('o$_reload'), tick: _tick);
      default:
        return _DashboardTab(
          key: ValueKey('d$_reload'),
          overview: ov,
          initialStatus: _dashStatus,
          tick: _tick,
          onMonth: (m) => _loadOverview(month: m),
          onRefresh: _refreshAll,
          onOpenTab: _selectTab,
        );
    }
  }
}

// ===========================================================================
// Common bits
// ===========================================================================
class _WebsiteNote extends StatelessWidget {
  const _WebsiteNote();

  @override
  Widget build(BuildContext context) {
    return MmcCard(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      color: MmcUi.amberBg,
      borderColor: MmcUi.amberBg,
      child: Row(
        children: [
          Icon(Icons.language_rounded, size: 18.sp, color: MmcUi.amber),
          SizedBox(width: 8.w),
          Expanded(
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

Widget _empty(String text, {IconData icon = Icons.inbox_outlined}) => Padding(
  padding: EdgeInsets.symmetric(vertical: 36.h),
  child: Column(
    children: [
      Icon(icon, size: 36.sp, color: MmcUi.muted),
      SizedBox(height: 10.h),
      Text(
        text,
        textAlign: TextAlign.center,
        style: MmcUi.t(14, color: MmcUi.muted),
      ),
    ],
  ),
);

Future<void> _openUrl(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || url.isEmpty) return;
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted)
      mmcSnack(context, 'Could not open the receipt.', error: true);
  } catch (_) {
    if (context.mounted)
      mmcSnack(context, 'Could not open the receipt.', error: true);
  }
}

class _Segment extends StatelessWidget {
  final List<List<String>> items;
  final String value;
  final ValueChanged<String> onChanged;
  const _Segment({
    required this.items,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36.h,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: items.map((c) {
          final sel = c[0] == value;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: InkWell(
              borderRadius: BorderRadius.circular(20.r),
              onTap: () => onChanged(c[0]),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sel ? MmcUi.gold : Colors.white,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: sel ? MmcUi.gold : MmcUi.border),
                ),
                child: Text(
                  c[1],
                  style: MmcUi.t(
                    13,
                    weight: FontWeight.w600,
                    color: sel ? Colors.white : MmcUi.dark,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ===========================================================================
// DASHBOARD: 6 cards + MMC bills
// ===========================================================================
class _DashboardTab extends StatefulWidget {
  final Map<String, dynamic> overview;
  final String initialStatus;
  final ValueListenable<int> tick;
  final ValueChanged<String> onMonth;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onOpenTab;
  const _DashboardTab({
    super.key,
    required this.overview,
    required this.initialStatus,
    required this.tick,
    required this.onMonth,
    required this.onRefresh,
    required this.onOpenTab,
  });

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  static const _chips = [
    ['all', 'All'],
    ['outstanding', 'Outstanding'],
    ['under_verification', 'Under Verification'],
    ['partial', 'Partially Paid'],
    ['overdue', 'Overdue'],
    ['defaulter', 'Defaulter'],
    ['paid', 'Paid'],
  ];

  late String _status = _chips.any((c) => c[0] == widget.initialStatus)
      ? widget.initialStatus
      : 'all';
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic> _pg = {};
  Map<String, dynamic> _totals = {};
  int _req = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  /// Bills list ka mahina - default "All months" (website jaisa). KPI cards overview ke mahine se.
  String _month = 'all';

  /// KPI cards jis mahine ke hain
  String get _kpiMonth {
    final m = mmcStr(widget.overview['selected_month']);
    return m.isEmpty ? 'all' : m;
  }

  @override
  void initState() {
    super.initState();
    _load();
    widget.tick.addListener(_onTick);
  }

  @override
  void dispose() {
    widget.tick.removeListener(_onTick);
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Auto refresh: jitne bills dikh rahe hain utne hi (Load more wale bhi) chupchap dobara
  void _onTick() {
    if (_loading || _loadingMore) return;
    _load(silent: true);
  }

  Future<void> _load({int page = 1, bool silent = false}) async {
    if (!silent) {
      setState(() {
        if (page == 1) {
          _loading = true;
        } else {
          _loadingMore = true;
        }
        _error = null;
      });
    }
    try {
      final req = ++_req;
      final d = await MmcPayApi.instance.committee('/bills', {
        // Defaulter / status filter par saare mahine (defaulter purane mahine ka hota hai)
        'month': _status == 'defaulter' ? 'all' : _month,
        'status': _status,
        'search': _searchCtrl.text.trim(),
        'page': silent ? 1 : page,
        'per_page': silent
            ? (_rows.length < 25
                  ? 25
                  : (_rows.length > 100 ? 100 : _rows.length))
            : 25,
      });
      // Beech mein filter / mahina / search badla -> purana jawab chhod do
      if (!mounted || req != _req) return;
      setState(() {
        final recs = mmcList(d['records']);
        if (silent) {
          // per_page badla tha -> "Load more" sahi chale isliye page 25 ke hisaab se
          final shown = recs.length;
          final total = mmcInt(mmcMap(d['pagination'])['total']) ?? shown;
          _rows = recs;
          _pg = {
            'page': (shown / 25).ceil().clamp(1, 9999),
            'last_page': (total / 25).ceil().clamp(1, 9999),
            'total': total,
          };
        } else {
          _rows = page == 1 ? recs : [..._rows, ...recs];
          _pg = mmcMap(d['pagination']);
        }
        _totals = mmcMap(d['totals']);
      });
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted && !silent) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _load());
  }

  @override
  Widget build(BuildContext context) {
    final ov = widget.overview;
    final k = mmcMap(ov['kpis']);
    final rules = mmcMap(ov['rules']);
    final months = mmcList(ov['months']);
    final ready = mmcBool(ov['payment_details_ready']);
    final page = mmcInt(_pg['page']) ?? 1;
    final last = mmcInt(_pg['last_page']) ?? 1;
    final monthLabel = months.firstWhere(
      (m) => mmcStr(m['key']) == _kpiMonth,
      orElse: () => {'label': 'All months'},
    )['label'];

    return RefreshIndicator(
      color: MmcUi.dark,
      onRefresh: widget.onRefresh,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
        children: [
          if (mmcStr(rules['text']).isNotEmpty)
            MmcCard(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              color: const Color(0xFFF3EEDC),
              borderColor: MmcUi.border,
              child: Text(mmcStr(rules['text']), style: MmcUi.t(12.5)),
            ),
          if (!ready) ...[
            SizedBox(height: 10.h),
            MmcCard(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              color: MmcUi.redBg,
              borderColor: MmcUi.redBg,
              child: Text(
                'Payment details (UPI / bank / QR) are not added yet, so residents cannot pay. Please add them on the Stayo website.',
                style: MmcUi.t(12.5, color: MmcUi.red),
              ),
            ),
          ],
          SizedBox(height: 12.h),
          // 6 cards (website jaise)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10.h,
            crossAxisSpacing: 10.w,
            childAspectRatio: 1.55,
            children: [
              _kpi(
                'Total units',
                '${mmcInt(k['total_units']) ?? 0}',
                '${mmcInt(k['billed_units']) ?? 0} on MMC billing',
              ),
              _kpi(
                'MMC bills',
                '${mmcInt(k['bills_in_month']) ?? 0}',
                '$monthLabel · ${mmcStr(k['formatted_billed_amount'], '₹0')}',
              ),
              _kpi(
                'Collection',
                mmcStr(k['formatted_collected'], '₹0'),
                '$monthLabel',
                tone: MmcUi.green,
              ),
              _kpi(
                'Awaiting verification',
                '${mmcInt(k['awaiting_verification']) ?? 0}',
                'Resident payments to check',
                tone: (mmcInt(k['awaiting_verification']) ?? 0) > 0
                    ? MmcUi.amber
                    : null,
                onTap: () => widget.onOpenTab(MmcAssocTab.verification),
              ),
              _kpi(
                'Overdue bills',
                '${mmcInt(k['overdue_bills']) ?? 0}',
                '$monthLabel',
                tone: (mmcInt(k['overdue_bills']) ?? 0) > 0 ? MmcUi.red : null,
                onTap: () => _setStatus('overdue'),
              ),
              _kpi(
                'Defaulters',
                '${mmcInt(k['defaulter_bills']) ?? 0}',
                'Outstanding ${mmcStr(k['formatted_outstanding_total'], '₹0')}',
                tone: (mmcInt(k['defaulter_bills']) ?? 0) > 0
                    ? MmcUi.red
                    : null,
                onTap: () => _setStatus('defaulter'),
              ),
            ],
          ),
          SizedBox(height: 16.h),

          // MMC bills
          MmcCard(
            padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 10.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MMC bills',
                            style: MmcUi.t(16, weight: FontWeight.w700),
                          ),
                          Text(
                            '${mmcInt(_pg['total']) ?? 0} bill${(mmcInt(_pg['total']) ?? 0) == 1 ? '' : 's'}'
                            '${mmcStr(_totals['formatted_balance']).isNotEmpty ? ' · ${mmcStr(_totals['formatted_balance'])} pending' : ''}',
                            style: MmcUi.t(12.5, color: MmcUi.muted),
                          ),
                        ],
                      ),
                    ),
                    if (months.isNotEmpty) _monthPicker(months),
                  ],
                ),
                SizedBox(height: 10.h),
                _Segment(items: _chips, value: _status, onChanged: _setStatus),
                SizedBox(height: 10.h),
                TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearch,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _load(),
                  style: MmcUi.t(14),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search unit, resident or bill no.',
                    hintStyle: MmcUi.t(13.5, color: MmcUi.muted),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 20.sp,
                      color: MmcUi.muted,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF9F7EF),
                    contentPadding: EdgeInsets.symmetric(vertical: 10.h),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                      borderSide: const BorderSide(color: MmcUi.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                      borderSide: const BorderSide(color: MmcUi.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                      borderSide: const BorderSide(color: MmcUi.dark),
                    ),
                  ),
                ),
                if (_status == 'defaulter') ...[
                  SizedBox(height: 8.h),
                  Text(
                    'Showing defaulter bills from all months (unpaid for more than 60 days).',
                    style: MmcUi.t(12, color: MmcUi.muted),
                  ),
                ],
                SizedBox(height: 6.h),
                if (_loading)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 30.h),
                    child: const Center(
                      child: CircularProgressIndicator(color: MmcUi.dark),
                    ),
                  )
                else if (_error != null)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.h),
                    child: Column(
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: MmcUi.t(13.5, color: MmcUi.muted),
                        ),
                        TextButton(
                          onPressed: _load,
                          child: Text(
                            'Retry',
                            style: MmcUi.t(14, weight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_rows.isEmpty)
                  _empty(
                    _status == 'all'
                        ? 'No MMC bills for this month yet.'
                        : 'No bills with this status.',
                  )
                else ...[
                  ..._rows.map(_billTile),
                  if (page < last)
                    Padding(
                      padding: EdgeInsets.only(top: 6.h),
                      child: MmcPrimaryButton(
                        label: 'Load more',
                        outlined: true,
                        loading: _loadingMore,
                        onPressed: () => _load(page: page + 1),
                      ),
                    ),
                ],
              ],
            ),
          ),
          SizedBox(height: 14.h),
          const _WebsiteNote(),
        ],
      ),
    );
  }

  void _setStatus(String s) {
    if (s == _status) return;
    setState(() => _status = s);
    _load();
  }

  Widget _monthPicker(List<Map<String, dynamic>> months) {
    final items = [
      ['all', 'All months'],
      ...months.map((m) => [mmcStr(m['key']), mmcStr(m['label'])]),
    ];
    final current = items.any((i) => i[0] == _month) ? _month : items.first[0];
    return Container(
      height: 36.h,
      padding: EdgeInsets.symmetric(horizontal: 10.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F7EF),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: MmcUi.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: current,
          isDense: true,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 20.sp,
            color: MmcUi.dark,
          ),
          items: items
              .map(
                (i) => DropdownMenuItem(
                  value: i[0],
                  child: Text(
                    i[1],
                    style: MmcUi.t(13, weight: FontWeight.w600),
                  ),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v == null || v == _month) return;
            setState(() => _month = v);
            _load();
            // KPI cards bhi usi mahine ke (website jaisa)
            widget.onMonth(v);
          },
        ),
      ),
    );
  }

  Widget _kpi(
    String title,
    String value,
    String sub, {
    Color? tone,
    VoidCallback? onTap,
  }) {
    final card = Container(
      padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 10.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF2),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: MmcUi.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MmcUi.t(11, weight: FontWeight.w600, color: MmcUi.muted),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: MmcUi.t(
                22,
                weight: FontWeight.w700,
                color: tone ?? MmcUi.dark,
              ),
            ),
          ),
          Text(
            sub,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: MmcUi.t(11, color: MmcUi.muted),
          ),
        ],
      ),
    );
    if (onTap == null) return card;
    return InkWell(
      borderRadius: BorderRadius.circular(14.r),
      onTap: onTap,
      child: card,
    );
  }

  Widget _billTile(Map<String, dynamic> b) {
    final block = mmcStr(b['block']);
    final unit = block.isNotEmpty
        ? '$block / ${mmcStr(b['unit_number'])}'
        : mmcStr(b['unit_number']);
    final balance = mmcNum(b['balance']);
    return InkWell(
      onTap: () async {
        final id = mmcInt(b['id']);
        if (id == null) return;
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MmcAssocBillScreen(billId: id)),
        );
      },
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFEFEADB))),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(unit, style: MmcUi.t(14.5, weight: FontWeight.w700)),
                  SizedBox(height: 2.h),
                  Text(
                    '${mmcStr(b['resident_name'], 'No resident')}${mmcBool(b['former_resident']) ? ' (former)' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MmcUi.t(12.5, color: MmcUi.muted),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '${mmcStr(b['bill_no'])} · ${mmcStr(b['month_short'])} · Due ${mmcStr(b['due_date'])}',
                    style: MmcUi.t(11.5, color: MmcUi.muted),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  mmcStr(b['formatted_amount']),
                  style: MmcUi.t(14.5, weight: FontWeight.w700),
                ),
                if (balance > 0 && mmcNum(b['paid_amount']) > 0)
                  Text(
                    'Due ${mmcStr(b['formatted_balance'])}',
                    style: MmcUi.t(11.5, color: MmcUi.red),
                  ),
                if (mmcNum(b['fine_amount']) > 0)
                  Text(
                    'Fine ${mmcStr(b['formatted_fine_amount'])}',
                    style: MmcUi.t(11.5, color: MmcUi.red),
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

// ===========================================================================
// VERIFICATION: resident ki bheji payments (Pending / Approved / Rejected)
// ===========================================================================
class _VerificationTab extends StatefulWidget {
  final ValueListenable<int> tick;
  const _VerificationTab({super.key, required this.tick});

  @override
  State<_VerificationTab> createState() => _VerificationTabState();
}

class _VerificationTabState extends State<_VerificationTab> {
  static const _seg = [
    ['submitted', 'Pending'],
    ['approved', 'Approved'],
    ['rejected', 'Rejected'],
  ];
  String _status = 'submitted';
  List<Map<String, dynamic>> _rows = [];
  int _pending = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    widget.tick.addListener(_onTick);
  }

  @override
  void dispose() {
    widget.tick.removeListener(_onTick);
    super.dispose();
  }

  void _onTick() {
    if (_loading) return;
    _load(silent: true);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final st = _status;
      final d = await MmcPayApi.instance.committee('/submissions', {
        'status': st,
      });
      if (!mounted || st != _status) return;
      setState(() {
        _rows = mmcList(d['records']);
        _pending = mmcInt(d['pending_count']) ?? 0;
      });
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: MmcUi.dark,
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
        children: [
          _Segment(
            items: _seg
                .map(
                  (s) => [
                    s[0],
                    s[0] == 'submitted' && _pending > 0
                        ? '${s[1]} ($_pending)'
                        : s[1],
                  ],
                )
                .toList(),
            value: _status,
            onChanged: (v) {
              if (v == _status) return;
              setState(() => _status = v);
              _load();
            },
          ),
          SizedBox(height: 12.h),
          if (_status == 'submitted')
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Text(
                'Match the UTR and amount in your bank / UPI statement, then approve or reject on the Stayo website.',
                style: MmcUi.t(12.5, color: MmcUi.muted),
              ),
            ),
          if (_loading)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 40.h),
              child: const Center(
                child: CircularProgressIndicator(color: MmcUi.dark),
              ),
            )
          else if (_error != null)
            MmcErrorView(message: _error!, onRetry: _load)
          else if (_rows.isEmpty)
            _empty(
              _status == 'submitted'
                  ? 'No payment is waiting for verification.'
                  : 'Nothing here yet.',
            )
          else
            ..._rows.map(
              (s) => Padding(
                padding: EdgeInsets.only(bottom: 10.h),
                child: _tile(s),
              ),
            ),
          SizedBox(height: 6.h),
          const _WebsiteNote(),
        ],
      ),
    );
  }

  Widget _tile(Map<String, dynamic> s) {
    final st = mmcStr(s['status']);
    final onTime = s['submitted_on_time'];
    return InkWell(
      borderRadius: BorderRadius.circular(14.r),
      onTap: () async {
        final id = mmcInt(s['bill_id']);
        if (id == null) return;
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MmcAssocBillScreen(billId: id)),
        );
      },
      child: MmcCard(
        padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 8.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unit ${mmcStr(s['unit_number'])} · ${mmcStr(s['month_year'])}',
                        style: MmcUi.t(14.5, weight: FontWeight.w700),
                      ),
                      Text(
                        mmcStr(s['resident_name'], '—'),
                        style: MmcUi.t(12.5, color: MmcUi.muted),
                      ),
                    ],
                  ),
                ),
                MmcStatusChip(
                  statusKey: st == 'submitted' ? 'under_verification' : st,
                  label: mmcStr(s['status_label']),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            MmcKv('Amount', mmcStr(s['formatted_amount']), strong: true),
            if (mmcStr(s['formatted_approved_amount']).isNotEmpty &&
                st == 'approved')
              MmcKv('Approved', mmcStr(s['formatted_approved_amount'])),
            MmcKv('UTR', mmcStr(s['transaction_id'])),
            MmcKv('Method', mmcStr(s['payment_method'])),
            MmcKv('Paid on', mmcStr(s['payment_date'])),
            MmcKv('Submitted', mmcStr(s['submitted_at'])),
            if (onTime != null)
              MmcKv(
                'Before fine deadline',
                onTime == true
                    ? 'Yes (${mmcStr(s['fine_deadline'])})'
                    : 'No (${mmcStr(s['fine_deadline'])})',
              ),
            if (mmcStr(s['receipt_no']).isNotEmpty)
              MmcKv('Receipt', mmcStr(s['receipt_no'])),
            if (mmcStr(s['reject_reason']).isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: 4.h, bottom: 4.h),
                child: Text(
                  'Reason: ${mmcStr(s['reject_reason'])}',
                  style: MmcUi.t(12.5, color: MmcUi.red),
                ),
              ),
            if (mmcStr(s['duplicate_warning']).isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: 4.h, bottom: 4.h),
                child: Text(
                  mmcStr(s['duplicate_warning']),
                  style: MmcUi.t(12.5, color: MmcUi.amber),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// RECEIPTS
// ===========================================================================
class _ReceiptsTab extends StatefulWidget {
  final ValueListenable<int> tick;
  const _ReceiptsTab({super.key, required this.tick});

  @override
  State<_ReceiptsTab> createState() => _ReceiptsTabState();
}

class _ReceiptsTabState extends State<_ReceiptsTab> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic> _pg = {};
  num _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    widget.tick.addListener(_onTick);
  }

  void _onTick() {
    if (_loading) return;
    _load(silent: true);
  }

  @override
  void dispose() {
    widget.tick.removeListener(_onTick);
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1, bool silent = false}) async {
    if (!silent) {
      setState(() {
        if (page == 1) {
          _loading = true;
        } else {
          _loadingMore = true;
        }
        _error = null;
      });
    }
    try {
      final q = _searchCtrl.text.trim();
      final d = await MmcPayApi.instance.committee('/receipts', {
        'search': q,
        'page': silent ? 1 : page,
        'per_page': silent
            ? (_rows.length < 25
                  ? 25
                  : (_rows.length > 100 ? 100 : _rows.length))
            : 25,
      });
      if (!mounted || q != _searchCtrl.text.trim()) return;
      setState(() {
        final recs = mmcList(d['records']);
        if (silent) {
          final total = mmcInt(mmcMap(d['pagination'])['total']) ?? recs.length;
          _rows = recs;
          _pg = {
            'page': (recs.length / 25).ceil().clamp(1, 9999),
            'last_page': (total / 25).ceil().clamp(1, 9999),
            'total': total,
          };
        } else {
          _rows = page == 1 ? recs : [..._rows, ...recs];
          _pg = mmcMap(d['pagination']);
        }
        _total = mmcNum(d['total_amount']);
      });
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted && !silent) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = mmcInt(_pg['page']) ?? 1;
    final last = mmcInt(_pg['last_page']) ?? 1;
    return RefreshIndicator(
      color: MmcUi.dark,
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(
                const Duration(milliseconds: 450),
                () => _load(),
              );
            },
            style: MmcUi.t(14),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search receipt, unit, resident or UTR',
              hintStyle: MmcUi.t(13.5, color: MmcUi.muted),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20.sp,
                color: MmcUi.muted,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(vertical: 10.h),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: MmcUi.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: MmcUi.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: MmcUi.dark),
              ),
            ),
          ),
          SizedBox(height: 10.h),
          if (!_loading && _error == null)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: Text(
                '${mmcInt(_pg['total']) ?? 0} receipts · Total ${mmcStr('₹${_total.toStringAsFixed(_total == _total.roundToDouble() ? 0 : 2)}')}',
                style: MmcUi.t(12.5, color: MmcUi.muted),
              ),
            ),
          if (_loading)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 40.h),
              child: const Center(
                child: CircularProgressIndicator(color: MmcUi.dark),
              ),
            )
          else if (_error != null)
            MmcErrorView(message: _error!, onRetry: _load)
          else if (_rows.isEmpty)
            _empty('No receipts yet.', icon: Icons.receipt_long_outlined)
          else ...[
            ..._rows.map(
              (r) => Padding(
                padding: EdgeInsets.only(bottom: 10.h),
                child: _tile(r),
              ),
            ),
            if (page < last)
              MmcPrimaryButton(
                label: 'Load more',
                outlined: true,
                loading: _loadingMore,
                onPressed: () => _load(page: page + 1),
              ),
          ],
        ],
      ),
    );
  }

  Widget _tile(Map<String, dynamic> r) {
    final view = mmcStr(r['receipt_url']);
    final dl = mmcStr(r['receipt_download_url']);
    return MmcCard(
      padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.receipt_long_rounded, color: MmcUi.green, size: 22.sp),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  mmcStr(r['receipt_no']),
                  style: MmcUi.t(14.5, weight: FontWeight.w700),
                ),
              ),
              Text(
                mmcStr(r['formatted_amount']),
                style: MmcUi.t(15, weight: FontWeight.w700, color: MmcUi.green),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            'Unit ${mmcStr(r['unit_number'])} · ${mmcStr(r['month_year'])} · ${mmcStr(r['resident_name'], '—')}',
            style: MmcUi.t(12.5, color: MmcUi.muted),
          ),
          Text(
            '${mmcStr(r['payment_date'])} · ${mmcStr(r['payment_method'])}'
            '${mmcStr(r['transaction_id']).isNotEmpty ? ' · UTR ${mmcStr(r['transaction_id'])}' : ''}',
            style: MmcUi.t(12, color: MmcUi.muted),
          ),
          Text(
            mmcStr(r['source_label']),
            style: MmcUi.t(11.5, color: MmcUi.muted),
          ),
          if (view.isNotEmpty || dl.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Row(
              children: [
                if (view.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => _openUrl(context, view),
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
                if (dl.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => _openUrl(context, dl),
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
        ],
      ),
    );
  }
}

// ===========================================================================
// PAYMENT DETAILS (jo residents ko dikhti hain)
// ===========================================================================
class _PaymentDetailsTab extends StatefulWidget {
  final ValueListenable<int> tick;
  const _PaymentDetailsTab({super.key, required this.tick});

  @override
  State<_PaymentDetailsTab> createState() => _PaymentDetailsTabState();
}

class _PaymentDetailsTabState extends State<_PaymentDetailsTab> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    widget.tick.addListener(_onTick);
  }

  @override
  void dispose() {
    widget.tick.removeListener(_onTick);
    super.dispose();
  }

  void _onTick() {
    if (_loading) return;
    _load(silent: true);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final d = await MmcPayApi.instance.committee('/payment-account');
      if (!mounted) return;
      setState(() => _data = d);
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null)
      return const Center(child: CircularProgressIndicator(color: MmcUi.dark));
    if (_error != null && _data == null)
      return MmcErrorView(message: _error!, onRetry: _load);
    final a = mmcMap(_data?['account']);
    final set = mmcBool(_data?['is_set']) && a.isNotEmpty;
    return RefreshIndicator(
      color: MmcUi.dark,
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
        children: [
          if (!set)
            MmcCard(
              color: MmcUi.redBg,
              borderColor: MmcUi.redBg,
              child: Text(
                'Payment details are not added yet. Residents cannot pay until you add your UPI ID / bank account / QR on the Stayo website (MMC → Payment Details).',
                style: MmcUi.t(13, color: MmcUi.red),
              ),
            )
          else ...[
            Text(
              'Residents see these details and pay directly to your association.',
              style: MmcUi.t(13, color: MmcUi.muted),
            ),
            SizedBox(height: 10.h),
            MmcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mmcStr(a['association_name'], 'Association'),
                    style: MmcUi.t(16, weight: FontWeight.w700),
                  ),
                  if (mmcStr(a['published_at']).isNotEmpty)
                    Text(
                      'Published ${mmcStr(a['published_at'])}',
                      style: MmcUi.t(12, color: MmcUi.muted),
                    ),
                  if (mmcBool(a['has_qr']) &&
                      mmcStr(a['qr_url']).isNotEmpty) ...[
                    SizedBox(height: 12.h),
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10.r),
                        child: Image.network(
                          mmcStr(a['qr_url']),
                          width: 200.w,
                          height: 200.w,
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, s) => SizedBox(
                            height: 80.h,
                            child: Center(
                              child: Text(
                                'QR could not be loaded',
                                style: MmcUi.t(13, color: MmcUi.muted),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: 8.h),
                  if (mmcStr(a['upi_id']).isNotEmpty)
                    MmcKv('UPI ID', mmcStr(a['upi_id'])),
                  if (mmcBool(a['has_bank'])) ...[
                    MmcKv('Account holder', mmcStr(a['account_holder'])),
                    MmcKv('Account no.', mmcStr(a['account_number'])),
                    MmcKv('IFSC', mmcStr(a['ifsc'])),
                    MmcKv('Bank', mmcStr(a['bank_name'])),
                    if (mmcStr(a['branch']).isNotEmpty)
                      MmcKv('Branch', mmcStr(a['branch'])),
                  ],
                ],
              ),
            ),
          ],
          SizedBox(height: 14.h),
          const _WebsiteNote(),
        ],
      ),
    );
  }
}

// ===========================================================================
// OLD RECORDS (naye flow se pehle ka hisaab)
// ===========================================================================
class _OldRecordsTab extends StatefulWidget {
  final ValueListenable<int> tick;
  const _OldRecordsTab({super.key, required this.tick});

  @override
  State<_OldRecordsTab> createState() => _OldRecordsTabState();
}

class _OldRecordsTabState extends State<_OldRecordsTab> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    widget.tick.addListener(_onTick);
  }

  void _onTick() {
    if (_loading) return;
    _load(silent: true);
  }

  @override
  void dispose() {
    widget.tick.removeListener(_onTick);
    _debounce?.cancel();
    _searchCtrl.dispose();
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
      final d = await MmcPayApi.instance.committee('/old-records', {
        'search': _searchCtrl.text.trim(),
      });
      if (!mounted) return;
      setState(() => _data = d);
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  String _money(num v) =>
      '₹${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2)}';

  @override
  Widget build(BuildContext context) {
    final rows = mmcList(_data?['records']);
    final t = mmcMap(_data?['totals']);
    return RefreshIndicator(
      color: MmcUi.dark,
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 450), _load);
            },
            style: MmcUi.t(14),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search unit',
              hintStyle: MmcUi.t(13.5, color: MmcUi.muted),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20.sp,
                color: MmcUi.muted,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(vertical: 10.h),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: MmcUi.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: MmcUi.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: MmcUi.dark),
              ),
            ),
          ),
          SizedBox(height: 10.h),
          if (_loading && _data == null)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 40.h),
              child: const Center(
                child: CircularProgressIndicator(color: MmcUi.dark),
              ),
            )
          else if (_error != null && _data == null)
            MmcErrorView(message: _error!, onRetry: _load)
          else ...[
            if (rows.isNotEmpty)
              MmcCard(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                color: const Color(0xFFF3EEDC),
                child: Column(
                  children: [
                    MmcKv('Total billed', _money(mmcNum(t['bill']))),
                    MmcKv('Total paid', _money(mmcNum(t['paid']))),
                    MmcKv(
                      'Total pending',
                      _money(mmcNum(t['balance'])),
                      strong: true,
                    ),
                  ],
                ),
              ),
            SizedBox(height: 10.h),
            if (rows.isEmpty)
              _empty('No old records added.', icon: Icons.history_rounded)
            else
              ...rows.map(
                (r) => Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: MmcCard(
                    padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 8.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Unit ${mmcStr(r['unit_number'])} · ${mmcStr(r['month_year'])}',
                                style: MmcUi.t(14.5, weight: FontWeight.w700),
                              ),
                            ),
                            MmcStatusChip(
                              statusKey: mmcNum(r['balance']) <= 0
                                  ? 'paid'
                                  : (mmcNum(r['paid_amount']) > 0
                                        ? 'partial'
                                        : 'overdue'),
                              label: mmcStr(r['status']),
                            ),
                          ],
                        ),
                        MmcKv('Bill', mmcStr(r['formatted_bill_amount'])),
                        MmcKv('Paid', mmcStr(r['formatted_paid_amount'])),
                        MmcKv(
                          'Pending',
                          mmcStr(r['formatted_balance']),
                          strong: true,
                        ),
                        if (mmcStr(r['paid_on']).isNotEmpty)
                          MmcKv(
                            'Paid on',
                            '${mmcStr(r['paid_on'])}${mmcStr(r['paid_via']).isNotEmpty ? ' · ${mmcStr(r['paid_via'])}' : ''}',
                          ),
                        if (mmcStr(r['notes']).isNotEmpty)
                          MmcKv('Notes', mmcStr(r['notes'])),
                      ],
                    ),
                  ),
                ),
              ),
          ],
          SizedBox(height: 6.h),
          const _WebsiteNote(),
        ],
      ),
    );
  }
}

// ===========================================================================
// COLLECTION REPORT (naye design mein - purani MMC Collection screen ki jagah)
//  Mahina · collected / billed · Total outstanding (is mahine + pichhle) · flats status-wise
//  · kaise aaya · pichhle 6 mahine · haal ki payments
// API: GET /committee/charges/collection?month_year=December 2026
// ===========================================================================
class _CollectionTab extends StatefulWidget {
  final ValueListenable<int> tick;
  final ValueChanged<String> onStatus;
  const _CollectionTab({super.key, required this.tick, required this.onStatus});

  @override
  State<_CollectionTab> createState() => _CollectionTabState();
}

class _CollectionTabState extends State<_CollectionTab> {
  Map<String, dynamic>? _data;
  String _month = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    widget.tick.addListener(_onTick);
  }

  @override
  void dispose() {
    widget.tick.removeListener(_onTick);
    super.dispose();
  }

  void _onTick() {
    if (_loading) return;
    _load(silent: true);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final d = await MmcPayApi.instance.getPath(
        '/committee/charges/collection',
        _month.isEmpty ? null : {'month_year': _month},
      );
      if (!mounted) return;
      setState(() {
        _data = d;
        _month = mmcStr(d['selected_month'], _month);
      });
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  static Color _hex(dynamic v, Color fallback) {
    final h = mmcStr(v).replaceAll('#', '').trim();
    if (h.length != 6) return fallback;
    final n = int.tryParse('FF$h', radix: 16);
    return n == null ? fallback : Color(n);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null)
      return const Center(child: CircularProgressIndicator(color: MmcUi.dark));
    if (_error != null && _data == null)
      return MmcErrorView(message: _error!, onRetry: _load);
    final d = _data ?? {};
    final month = mmcMap(d['month']);
    final out = mmcMap(d['outstanding']);
    final counts = mmcList(d['status_counts']);
    final modes = mmcMap(d['modes']);
    final trend = mmcList(d['trend']);
    final recent = mmcList(d['recent_payments']);
    final months = (d['available_months'] is List)
        ? (d['available_months'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final rate = mmcNum(month['collection_rate']).clamp(0, 100).toDouble();
    final online = mmcMap(modes['online']);
    final offline = mmcMap(modes['offline']);

    return RefreshIndicator(
      color: MmcUi.dark,
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 28.h),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'As of ${mmcStr(d['as_of'])}',
                  style: MmcUi.t(12.5, color: MmcUi.muted),
                ),
              ),
              if (months.isNotEmpty)
                Container(
                  height: 36.h,
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(color: MmcUi.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: months.contains(_month) ? _month : months.first,
                      isDense: true,
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20.sp,
                        color: MmcUi.dark,
                      ),
                      items: months
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(
                                m,
                                style: MmcUi.t(13, weight: FontWeight.w600),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v == null || v == _month) return;
                        setState(() => _month = v);
                        _load();
                      },
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 12.h),

          // Is mahine ka collection
          MmcCard(
            color: const Color(0xFFFFFDF2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'COLLECTED IN ${mmcStr(month['month_year']).toUpperCase()}',
                  style: MmcUi.t(
                    11.5,
                    weight: FontWeight.w600,
                    color: MmcUi.muted,
                  ),
                ),
                SizedBox(height: 6.h),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      mmcStr(month['formatted_collected'], '₹0'),
                      style: MmcUi.t(
                        26,
                        weight: FontWeight.w700,
                        color: MmcUi.green,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Padding(
                      padding: EdgeInsets.only(bottom: 4.h),
                      child: Text(
                        'of ${mmcStr(month['formatted_billed'], '₹0')} billed',
                        style: MmcUi.t(13, color: MmcUi.muted),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20.r),
                  child: LinearProgressIndicator(
                    value: rate / 100,
                    minHeight: 8.h,
                    backgroundColor: const Color(0xFFEFEADB),
                    color: MmcUi.green,
                  ),
                ),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${rate.toStringAsFixed(rate == rate.roundToDouble() ? 0 : 1)}% collected',
                        style: MmcUi.t(
                          12.5,
                          weight: FontWeight.w600,
                          color: MmcUi.green,
                        ),
                      ),
                    ),
                    Text(
                      '${mmcStr(month['formatted_outstanding'], '₹0')} outstanding',
                      style: MmcUi.t(
                        12.5,
                        weight: FontWeight.w600,
                        color: MmcUi.amber,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${mmcInt(month['billed_flats']) ?? 0} flats billed',
                  style: MmcUi.t(12, color: MmcUi.muted),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),

          // Total outstanding
          MmcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL OUTSTANDING',
                  style: MmcUi.t(
                    11.5,
                    weight: FontWeight.w600,
                    color: MmcUi.muted,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  mmcStr(out['formatted_total'], '₹0'),
                  style: MmcUi.t(
                    26,
                    weight: FontWeight.w700,
                    color: mmcNum(out['total']) > 0 ? MmcUi.red : MmcUi.dark,
                  ),
                ),
                Text(
                  (mmcInt(out['flats']) ?? 0) == 0
                      ? 'All flats have paid in full'
                      : '${mmcInt(out['flats'])} flat${mmcInt(out['flats']) == 1 ? ' has' : 's have'} not paid in full',
                  style: MmcUi.t(12.5, color: MmcUi.muted),
                ),
                SizedBox(height: 10.h),
                Row(
                  children: [
                    Expanded(
                      child: _miniBox(
                        'This month',
                        mmcStr(out['formatted_this_month'], '₹0'),
                        MmcUi.amber,
                        MmcUi.amberBg,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: _miniBox(
                        'Previous months',
                        mmcStr(out['formatted_previous_months'], '₹0'),
                        MmcUi.red,
                        MmcUi.redBg,
                      ),
                    ),
                  ],
                ),
                if (mmcNum(out['total']) > 0) ...[
                  SizedBox(height: 10.h),
                  MmcPrimaryButton(
                    label: 'See unpaid bills',
                    icon: Icons.list_alt_rounded,
                    onPressed: () => widget.onStatus('outstanding'),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 12.h),

          // Flats status-wise
          if (counts.isNotEmpty)
            MmcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Flats this month',
                          style: MmcUi.t(15, weight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '${mmcInt(d['total_flats']) ?? 0} units',
                        style: MmcUi.t(12.5, color: MmcUi.muted),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8.h,
                    crossAxisSpacing: 8.w,
                    childAspectRatio: 2.1,
                    children: counts.map((c) {
                      final key = mmcStr(c['key']);
                      final dot = _hex(c['status_dot'], MmcUi.muted);
                      final tappable =
                          key != 'no_bill' && (mmcInt(c['count']) ?? 0) > 0;
                      final box = Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: _hex(c['status_bg'], const Color(0xFFF6F7F9)),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 8.w,
                                  height: 8.w,
                                  decoration: BoxDecoration(
                                    color: dot,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 6.w),
                                Expanded(
                                  child: Text(
                                    mmcStr(c['status_label']),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: MmcUi.t(
                                      12.5,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (tappable)
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 16.sp,
                                    color: MmcUi.muted,
                                  ),
                              ],
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              '${mmcInt(c['count']) ?? 0} · ${mmcStr(c['formatted_amount'], '₹0')}',
                              style: MmcUi.t(14, weight: FontWeight.w700),
                            ),
                          ],
                        ),
                      );
                      return tappable
                          ? InkWell(
                              borderRadius: BorderRadius.circular(10.r),
                              onTap: () => widget.onStatus(key),
                              child: box,
                            )
                          : box;
                    }).toList(),
                  ),
                ],
              ),
            ),
          SizedBox(height: 12.h),

          // Kaise aaya
          MmcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How it was collected',
                  style: MmcUi.t(15, weight: FontWeight.w700),
                ),
                SizedBox(height: 6.h),
                MmcKv(
                  'Paid to association (UPI / bank / cash)',
                  '${mmcStr(offline['formatted_amount'], '₹0')} · ${mmcInt(offline['count']) ?? 0}',
                ),
                if ((mmcInt(online['count']) ?? 0) > 0)
                  MmcKv(
                    'Online (Razorpay, earlier)',
                    '${mmcStr(online['formatted_amount'], '₹0')} · ${mmcInt(online['count']) ?? 0}',
                  ),
              ],
            ),
          ),
          SizedBox(height: 12.h),

          // Pichhle 6 mahine
          if (trend.isNotEmpty)
            MmcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Last 6 months',
                          style: MmcUi.t(15, weight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '% collected',
                        style: MmcUi.t(12, color: MmcUi.muted),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  SizedBox(
                    height: 130.h,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: trend.map((t) {
                        final has = mmcBool(t['has_bills']);
                        final r = mmcNum(t['rate']).clamp(0, 100).toDouble();
                        final sel = mmcBool(t['is_selected']);
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4.w),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  has ? '${r.round()}%' : '—',
                                  style: MmcUi.t(
                                    11,
                                    weight: FontWeight.w600,
                                    color: has ? MmcUi.dark : MmcUi.muted,
                                  ),
                                ),
                                SizedBox(height: 4.h),
                                Container(
                                  height: has ? (6 + 84 * r / 100).h : 4.h,
                                  decoration: BoxDecoration(
                                    color: !has
                                        ? const Color(0xFFEFEADB)
                                        : (sel
                                              ? MmcUi.gold
                                              : MmcUi.gold.withValues(
                                                  alpha: 0.45,
                                                )),
                                    borderRadius: BorderRadius.circular(6.r),
                                  ),
                                ),
                                SizedBox(height: 6.h),
                                Text(
                                  mmcStr(t['short']),
                                  style: MmcUi.t(
                                    11.5,
                                    weight: sel
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: sel ? MmcUi.dark : MmcUi.muted,
                                  ),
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
            ),
          SizedBox(height: 12.h),

          // Haal ki payments
          MmcCard(
            padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 6.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recent payments',
                  style: MmcUi.t(15, weight: FontWeight.w700),
                ),
                SizedBox(height: 4.h),
                if (recent.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    child: Text(
                      'No payments yet.',
                      style: MmcUi.t(13, color: MmcUi.muted),
                    ),
                  )
                else
                  ...recent.map(
                    (r) => Container(
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Color(0xFFEFEADB)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${mmcStr(r['unit_number'])} · ${mmcStr(r['name'], '—')}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: MmcUi.t(14, weight: FontWeight.w600),
                                ),
                                Text(
                                  '${mmcStr(r['paid_on'])} · ${mmcStr(r['month_year'])}${mmcBool(r['is_part']) ? ' (part)' : ''}',
                                  style: MmcUi.t(12, color: MmcUi.muted),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                mmcStr(r['formatted_amount']),
                                style: MmcUi.t(
                                  14,
                                  weight: FontWeight.w700,
                                  color: MmcUi.green,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                mmcStr(r['mode']),
                                style: MmcUi.t(
                                  11.5,
                                  weight: FontWeight.w600,
                                  color: MmcUi.muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (mmcStr(d['rules_text']).isNotEmpty) ...[
            SizedBox(height: 12.h),
            Text(
              mmcStr(d['rules_text']),
              textAlign: TextAlign.center,
              style: MmcUi.t(12, color: MmcUi.muted),
            ),
          ],
          SizedBox(height: 12.h),
          const _WebsiteNote(),
        ],
      ),
    );
  }

  Widget _miniBox(String label, String value, Color fg, Color bg) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: MmcUi.t(12, color: MmcUi.muted)),
          SizedBox(height: 2.h),
          Text(
            value,
            style: MmcUi.t(17, weight: FontWeight.w700, color: fg),
          ),
        ],
      ),
    );
  }
}
