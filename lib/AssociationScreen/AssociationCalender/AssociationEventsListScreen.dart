import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:property_association_or_resident/AssociationScreen/AssociationCalender/AssociationCalender.dart';
import 'package:property_association_or_resident/Core/Constant/appColor.dart';
import 'package:property_association_or_resident/Core/Utils/showMessage.dart';

/// Association: apne banaye Events / Meetings ki list (pehle app mein dekhne ki koi jagah nahi thi).
///  GET    /api/v1/association-calendar        -> list (sirf events, announcement copies nahi)
///  DELETE /api/v1/association-calendar/{id}   -> cancel (residents ko "Event Cancelled" notification)
class AssociationEventsListScreen extends StatefulWidget {
  const AssociationEventsListScreen({super.key});

  @override
  State<AssociationEventsListScreen> createState() =>
      _AssociationEventsListScreenState();
}

const String _kApiBase = 'https://admin.ascentpms.care/rahhul/api/v1';

class _AssociationEventsListScreenState
    extends State<AssociationEventsListScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _events = [];
  bool _showUpcoming = true;
  int? _deletingId;

  late final Dio _dio = _buildDio();

  Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final box = Hive.isBoxOpen("associationdata")
              ? Hive.box("associationdata")
              : await Hive.openBox("associationdata");
          final token = box.get("token");
          if (token != null && token.toString().isNotEmpty) {
            options.headers["Authorization"] = "Bearer $token";
          }
          handler.next(options);
        },
      ),
    );
    return dio;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _todayIso() {
    final d = DateTime.now();
    return "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
  }

  String _msg(Object e, String fallback) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (e.response == null)
        return "No internet connection. Please try again.";
    }
    return fallback;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _dio.get('$_kApiBase/association-calendar');
      final body = res.data;
      final raw = body is Map ? (body['data'] ?? body['events']) : null;
      final list = raw is List
          ? raw
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        _events = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _msg(e, "Could not load events.");
        _loading = false;
      });
    }
  }

  /// Event beet gaya? Backend "is_past" deta hai (end time nikal gaya to past - din khatam hone ka intezaar nahi).
  /// Purana backend ho to pehle jaisa: sirf date se.
  bool _isPast(Map<String, dynamic> e) {
    final p = e['is_past'];
    if (p is bool) return p;
    if (p != null) return p.toString() == '1' || p.toString() == 'true';
    final d = e['event_date']?.toString() ?? '';
    return d.isNotEmpty && d.compareTo(_todayIso()) < 0;
  }

  List<Map<String, dynamic>> get _upcoming {
    final l = _events.where((e) => !_isPast(e)).toList();
    l.sort((a, b) {
      final c = (a['event_date']?.toString() ?? '').compareTo(
        b['event_date']?.toString() ?? '',
      );
      return c != 0
          ? c
          : (a['event_time']?.toString() ?? '').compareTo(
              b['event_time']?.toString() ?? '',
            );
    });
    return l;
  }

  List<Map<String, dynamic>> get _past {
    final l = _events.where(_isPast).toList();
    l.sort(
      (a, b) => (b['event_date']?.toString() ?? '').compareTo(
        a['event_date']?.toString() ?? '',
      ),
    );
    return l;
  }

  Future<void> _cancel(Map<String, dynamic> ev) async {
    final id = int.tryParse(ev['id']?.toString() ?? '');
    if (id == null || _deletingId != null) return;
    final title = ev['title']?.toString() ?? 'this event';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.scaffoldBg,
        title: Text(
          "Cancel event?",
          style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
        ),
        content: Text(
          "Cancel \"$title\"? Residents will be notified.",
          style: GoogleFonts.outfit(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              "No",
              style: GoogleFonts.outfit(color: AppColors.heading),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              "Yes, cancel",
              style: GoogleFonts.outfit(color: const Color(0xFFDC2626)),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _deletingId = id);
    try {
      await _dio.delete('$_kApiBase/association-calendar/$id');
      if (!mounted) return;
      setState(() {
        _events.removeWhere((e) => e['id']?.toString() == id.toString());
        _deletingId = null;
      });
      showSuccessSnackBar("Event cancelled");
    } catch (e) {
      if (!mounted) return;
      setState(() => _deletingId = null);
      showErrorSnackBar(_msg(e, "Could not cancel the event."));
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _showUpcoming ? _upcoming : _past;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppColors.scaffoldBg,
        automaticallyImplyLeading: false,
        titleSpacing: 20.w,
        title: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 41.w,
                height: 41.h,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color.fromRGBO(16, 28, 22, 0.3),
                  ),
                  borderRadius: BorderRadius.circular(4.r),
                ),
                child: Icon(
                  Icons.arrow_back,
                  color: const Color(0xff101C16),
                  size: 16.sp,
                ),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Events & Meetings",
                    style: GoogleFonts.outfit(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xff292832),
                    ),
                  ),
                  Text(
                    "Scheduled for your society",
                    style: GoogleFonts.outfit(
                      fontSize: 13.sp,
                      color: const Color.fromRGBO(42, 41, 51, 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 14.w),
            child: GestureDetector(
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const Associationcalender()),
              ),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: AppColors.heading,
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Row(
                  children: [
                    Icon(Icons.add, size: 16.sp, color: Colors.white),
                    SizedBox(width: 4.w),
                    Text(
                      "Add",
                      style: GoogleFonts.outfit(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.heading,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 24.h),
          children: [
            Row(
              children: [
                _tab("Upcoming (${_upcoming.length})", true),
                SizedBox(width: 10.w),
                _tab("Past (${_past.length})", false),
              ],
            ),
            SizedBox(height: 16.h),
            if (_loading)
              Padding(
                padding: EdgeInsets.only(top: 60.h),
                child: const Center(
                  child: CircularProgressIndicator(color: Color(0xffB8860B)),
                ),
              )
            else if (_error != null)
              _emptyBox(_error!, showRetry: true)
            else if (shown.isEmpty)
              _emptyBox(_showUpcoming ? "No upcoming events" : "No past events")
            else
              ...shown.map(_eventCard),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, bool upcoming) {
    final selected = _showUpcoming == upcoming;
    return GestureDetector(
      onTap: () => setState(() => _showUpcoming = upcoming),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: selected ? AppColors.heading : Colors.white,
          borderRadius: BorderRadius.circular(30.r),
          border: Border.all(
            color: selected
                ? AppColors.heading
                : const Color.fromRGBO(16, 28, 22, 0.25),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : const Color(0xff101C16),
          ),
        ),
      ),
    );
  }

  Widget _emptyBox(String text, {bool showRetry = false}) {
    return Container(
      margin: EdgeInsets.only(top: 20.h),
      padding: EdgeInsets.symmetric(vertical: 36.h, horizontal: 20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color.fromRGBO(16, 28, 22, 0.12)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.event_busy_outlined,
            size: 40.sp,
            color: const Color(0xffB8860B),
          ),
          SizedBox(height: 10.h),
          Text(
            text,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 15.sp,
              fontWeight: FontWeight.w500,
              color: AppColors.heading,
            ),
          ),
          if (showRetry) ...[
            SizedBox(height: 8.h),
            TextButton(
              onPressed: _load,
              child: Text(
                "Retry",
                style: GoogleFonts.outfit(color: const Color(0xffB8860B)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Padding(
      padding: EdgeInsets.only(top: 6.h),
      child: Row(
        children: [
          Icon(icon, size: 16.sp, color: const Color.fromRGBO(16, 28, 22, 0.5)),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontSize: 14.sp,
                color: const Color.fromRGBO(16, 28, 22, 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _eventCard(Map<String, dynamic> ev) {
    final id = int.tryParse(ev['id']?.toString() ?? '');
    final typeLabel = (ev['event_type_label'] ?? ev['event_type'] ?? 'Meeting')
        .toString();
    final desc = (ev['description'] ?? '').toString().trim();

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color.fromRGBO(16, 28, 22, 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color.fromRGBO(184, 134, 11, 0.12),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        typeLabel.toUpperCase(),
                        style: GoogleFonts.outfit(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xff8a6508),
                        ),
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      (ev['title'] ?? ev['event_title'] ?? 'Event').toString(),
                      style: GoogleFonts.outfit(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading,
                      ),
                    ),
                  ],
                ),
              ),
              if (_showUpcoming && id != null)
                GestureDetector(
                  onTap: () => _cancel(ev),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6.r),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: _deletingId == id
                        ? SizedBox(
                            width: 14.w,
                            height: 14.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFDC2626),
                            ),
                          )
                        : Text(
                            "Cancel",
                            style: GoogleFonts.outfit(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFFDC2626),
                            ),
                          ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 4.h),
          _row(
            Icons.calendar_today_outlined,
            (ev['event_date_formatted'] ?? ev['date'] ?? '-').toString(),
          ),
          _row(
            Icons.access_time,
            (ev['time_range'] ?? ev['time'] ?? '-').toString(),
          ),
          _row(Icons.location_on_outlined, (ev['location'] ?? '-').toString()),
          _row(
            Icons.groups_outlined,
            "For: ${(ev['event_for_label'] ?? 'All').toString()}",
          ),
          _row(
            Icons.person_outline,
            "Organized by ${(ev['organized_by'] ?? 'Association').toString()}",
          ),
          if (desc.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Text(
              desc,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontSize: 13.sp,
                color: const Color.fromRGBO(16, 28, 22, 0.65),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
