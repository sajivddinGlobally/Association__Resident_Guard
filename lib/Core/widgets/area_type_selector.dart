import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

/// "Issue Scope / Area" selector (17 Dec 2026) - Complaint screen wala hi design.
/// Value: "inside_house" (flat / unit ke andar) ya "common_area" (society ka common area).
/// Service Request screens (Association + Resident) isi ko use karti hain.
class AreaTypeSelector extends StatelessWidget {
  const AreaTypeSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.title = "Issue Scope / Area",
  });

  static const String insideHouse = "inside_house";
  static const String commonArea = "common_area";

  final String value;
  final ValueChanged<String> onChanged;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.outfit(
            fontSize: 19.sp,
            fontWeight: FontWeight.w500,
            color: const Color(0xff101C16),
            letterSpacing: -0.2,
          ),
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            Expanded(
              child: _option(
                optionValue: insideHouse,
                emoji: "🏠",
                label: "Inside Flat / House",
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _option(
                optionValue: commonArea,
                emoji: "🏢",
                label: "Common Area",
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _option({
    required String optionValue,
    required String emoji,
    required String label,
  }) {
    final bool selected = value == optionValue;
    return GestureDetector(
      onTap: () => onChanged(optionValue),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 10.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: selected ? const Color(0xFFB8860B) : const Color(0xFFD9D9D0),
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: TextStyle(fontSize: 20.sp)),
            SizedBox(width: 8.w),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 16.sp,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected
                      ? const Color(0xFF101C16)
                      : const Color(0xFF666666),
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
