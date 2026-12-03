import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:property_association_or_resident/Core/AuthService/AuthServiceProvider.dart';
import 'package:property_association_or_resident/Core/Constant/appColor.dart';
import 'package:property_association_or_resident/Core/Utils/showMessage.dart';

/// Dropdown mein "Custom time" ki value (asli shift id nahi)
const String kCustomShiftValue = "__custom_shift__";

/// Guard ka shift time KHUD bharo (sirf Morning / Evening / Night nahi).
/// Start + End time chuno (naam optional) -> backend par save -> {id, name, timings} wapas.
/// Cancel kiya to null.
Future<Map<String, dynamic>?> showCustomShiftSheet(
  BuildContext context,
  WidgetRef ref,
) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.scaffoldBg,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (_) => _CustomShiftSheet(ref: ref),
  );
}

class _CustomShiftSheet extends StatefulWidget {
  final WidgetRef ref;
  const _CustomShiftSheet({required this.ref});

  @override
  State<_CustomShiftSheet> createState() => _CustomShiftSheetState();
}

class _CustomShiftSheetState extends State<_CustomShiftSheet> {
  final _nameCtrl = TextEditingController();
  TimeOfDay? _start;
  TimeOfDay? _end;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String _api(TimeOfDay t) =>
      "${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";

  String _label(TimeOfDay? t) {
    if (t == null) return "Select";
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    return "${h.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} ${t.period == DayPeriod.am ? "AM" : "PM"}";
  }

  Future<void> _pick(bool start) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (start ? _start : _end) ??
          (start ? const TimeOfDay(hour: 9, minute: 0) : const TimeOfDay(hour: 18, minute: 0)),
    );
    if (picked != null) setState(() => start ? _start = picked : _end = picked);
  }

  Future<void> _save() async {
    if (_start == null || _end == null) {
      showErrorSnackBar("Please select both start and end time");
      return;
    }
    if (_start!.hour == _end!.hour && _start!.minute == _end!.minute) {
      showErrorSnackBar("Start and end time cannot be the same");
      return;
    }
    setState(() => _saving = true);
    try {
      final shift = await widget.ref.read(authServiceProvider).createGuardShift(
            startTime: _api(_start!),
            endTime: _api(_end!),
            name: _nameCtrl.text,
          );
      if (mounted) Navigator.pop(context, shift);
    } catch (e) {
      var msg = "Could not save the shift time. Please try again.";
      if (e is DioException && e.response?.data is Map) {
        msg = (e.response?.data["message"] ?? msg).toString();
      }
      showErrorSnackBar(msg);
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _timeBox(String label, TimeOfDay? value, bool start) {
    return Expanded(
      child: InkWell(
        onTap: _saving ? null : () => _pick(start),
        borderRadius: BorderRadius.circular(8.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: const Color.fromRGBO(16, 28, 22, 0.6), width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.outfit(
                      fontSize: 12.sp, color: const Color.fromRGBO(16, 28, 22, 0.6))),
              SizedBox(height: 4.h),
              Row(
                children: [
                  Expanded(
                    child: Text(_label(value),
                        style: GoogleFonts.outfit(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.heading)),
                  ),
                  Icon(Icons.access_time, size: 18.sp, color: AppColors.heading),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Custom shift time",
                  style: GoogleFonts.outfit(
                      fontSize: 18.sp, fontWeight: FontWeight.w600, color: AppColors.heading)),
              SizedBox(height: 4.h),
              Text("Enter the guard's own duty timing.",
                  style: GoogleFonts.outfit(
                      fontSize: 13.sp, color: const Color.fromRGBO(16, 28, 22, 0.6))),
              SizedBox(height: 16.h),
              Row(
                children: [
                  _timeBox("Start time", _start, true),
                  SizedBox(width: 12.w),
                  _timeBox("End time", _end, false),
                ],
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: _nameCtrl,
                enabled: !_saving,
                maxLength: 60,
                style: GoogleFonts.outfit(fontSize: 15.sp, color: AppColors.heading),
                decoration: InputDecoration(
                  isDense: true,
                  counterText: "",
                  hintText: "Shift name (optional), e.g. Day Duty",
                  hintStyle: GoogleFonts.outfit(
                      fontSize: 14.sp, color: const Color.fromRGBO(0, 0, 0, 0.45)),
                  contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.r)),
                ),
              ),
              SizedBox(height: 16.h),
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.heading,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                  ),
                  child: _saving
                      ? SizedBox(
                          width: 20.w,
                          height: 20.w,
                          child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text("Save shift time",
                          style: GoogleFonts.outfit(fontSize: 15.sp, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
