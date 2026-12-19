import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:property_association_or_resident/Core/Constant/appColor.dart';
import 'package:property_association_or_resident/Core/Utils/showMessage.dart';
import 'package:property_association_or_resident/ResidentScreen/Model/ResidentCommunityContactResModel.dart';
import 'package:url_launcher/url_launcher.dart';

import 'provider/residentCommunityContactProvider.dart';

class Communitycontactsscreen extends ConsumerStatefulWidget {
  const Communitycontactsscreen({super.key});

  @override
  ConsumerState<Communitycontactsscreen> createState() =>
      _CommunitycontactsscreenState();
}

class _CommunitycontactsscreenState
    extends ConsumerState<Communitycontactsscreen> {
  Future<void> _makeCall(String telUriOrPhone) async {
    try {
      final String cleanPhone = telUriOrPhone
          .replaceFirst('tel:', '')
          .replaceAll(RegExp(r'\s+'), '');

      final Uri uri = Uri(scheme: 'tel', path: cleanPhone);

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        final bool launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!launched) {
          showErrorSnackBar("Could not open dialer for $cleanPhone");
        }
      }
    } catch (e) {
      showErrorSnackBar("Unable to make call: $e");
      log("Error making call: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final communityContactState = ref.watch(residentCommunityContactProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppColors.scaffoldBg,
        automaticallyImplyLeading: false,
        titleSpacing: 20.w,
        title: Align(
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                },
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
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Community Contacts",
                    style: GoogleFonts.outfit(
                      fontSize: 19.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.heading,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    "Contact your community support team",
                    style: GoogleFonts.outfit(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w500,
                      color: const Color.fromRGBO(42, 41, 51, 0.65),
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: communityContactState.when(
        data: (data) {
          // Sirf wahi contact dikhao jiska number ho (khaali card / bina number ka "Call" nahi)
          final all = data.data.sections.isNotEmpty
              ? data.data.sections
              : [data.data.caretaker, data.data.associationRepresentative];
          final contacts = all
              .where((c) => _hasPhone(c.phone, c.callAction.telUri))
              .toList();

          if (contacts.isEmpty) {
            return RefreshIndicator(
              color: AppColors.heading,
              onRefresh: () =>
                  ref.refresh(residentCommunityContactProvider.future),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 80.h),
                children: [
                  Icon(
                    Icons.support_agent_rounded,
                    size: 46.sp,
                    color: const Color(0xffB8860B),
                  ),
                  SizedBox(height: 14.h),
                  Text(
                    "No contacts added yet",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.heading,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    "Your association has not added caretaker or committee contact numbers yet.",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 14.sp,
                      color: const Color.fromRGBO(16, 28, 22, 0.6),
                    ),
                  ),
                ],
              ),
            );
          }

          // Section ke hisaab se group (Caretaker / Association Representative / ...)
          final groups = <String, List<AssociationRepresentative>>{};
          for (final c in contacts) {
            final title = c.sectionTitle.trim().isNotEmpty
                ? c.sectionTitle.trim()
                : "Contacts";
            groups.putIfAbsent(title, () => []).add(c);
          }

          return RefreshIndicator(
            color: AppColors.heading,
            onRefresh: () =>
                ref.refresh(residentCommunityContactProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 24.h),
              children: [
                for (final entry in groups.entries) ...[
                  Padding(
                    padding: EdgeInsets.only(top: 10.h, bottom: 10.h),
                    child: Text(
                      entry.key,
                      style: GoogleFonts.outfit(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color.fromRGBO(16, 28, 22, 0.7),
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  for (final c in entry.value)
                    Padding(
                      padding: EdgeInsets.only(bottom: 12.h),
                      child: personCard(
                        name: c.name,
                        role: c.subtitle,
                        phone: c.phone,
                        badge: c.badge,
                        icon: c.icon == "users"
                            ? Icons.groups_rounded
                            : Icons.person_rounded,
                        telUri: c.callAction.telUri,
                      ),
                    ),
                ],
              ],
            ),
          );
        },
        error: (error, stackTrace) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(24.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 40.sp,
                    color: Colors.grey.shade500,
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    "Could not load contacts",
                    style: GoogleFonts.outfit(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.heading,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  TextButton(
                    onPressed: () =>
                        ref.refresh(residentCommunityContactProvider),
                    child: Text(
                      "Retry",
                      style: GoogleFonts.outfit(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.heading,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        loading: () {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.heading),
          );
        },
      ),
    );
  }

  bool _hasPhone(String phone, String telUri) {
    final digits = '$phone $telUri'.replaceAll(RegExp(r'\D'), '');
    return digits.length >= 6;
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return "";
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  Widget personCard({
    required String name,
    required String role,
    required String phone,
    required String badge,
    required IconData icon,
    String? telUri,
  }) {
    const gold = Color(0xffB8860B);
    final displayName = name.trim().isNotEmpty
        ? name.trim()
        : (badge.trim().isNotEmpty ? badge.trim() : "Contact");
    final initials = _initials(name);
    final callTarget = telUri != null && telUri.isNotEmpty ? telUri : phone;
    return Container(
      padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: const Color(0xffE8E1C8)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff101C16).withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46.w,
            height: 46.w,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: gold.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: initials.isNotEmpty
                ? Text(
                    initials,
                    style: GoogleFonts.outfit(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: gold,
                    ),
                  )
                : Icon(icon, size: 22.sp, color: gold),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.heading,
                        ),
                      ),
                    ),
                    if (badge.trim().isNotEmpty &&
                        badge.trim().toLowerCase() !=
                            displayName.toLowerCase()) ...[
                      SizedBox(width: 6.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: gold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(50.r),
                        ),
                        child: Text(
                          badge.trim(),
                          style: GoogleFonts.outfit(
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w600,
                            color: gold,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (role.trim().isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    role.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 13.sp,
                      color: const Color.fromRGBO(16, 28, 22, 0.6),
                    ),
                  ),
                ],
                SizedBox(height: 4.h),
                Text(
                  phone.trim().isNotEmpty
                      ? phone.trim()
                      : callTarget.replaceFirst('tel:', ''),
                  style: GoogleFonts.outfit(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                    color: AppColors.heading,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Material(
            color: AppColors.heading,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _makeCall(callTarget),
              child: Padding(
                padding: EdgeInsets.all(11.w),
                child: Icon(
                  Icons.call_rounded,
                  color: Colors.white,
                  size: 20.sp,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
