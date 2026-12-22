import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:property_association_or_resident/Core/AuthService/AuthServiceProvider.dart';
import 'package:property_association_or_resident/Core/Constant/appColor.dart';
import 'package:property_association_or_resident/Core/Utils/showMessage.dart';

/// Unit details: flat ka Owner + Tenant (Association).
///  - Vacant (koi owner nahi)  -> "Add Owner"
///  - Owner hai, tenant nahi  -> "Add Tenant", "Change Owner", "Remove Owner"
///  - Tenant hai              -> "Move Out Tenant", "Change Owner"
/// API: GET/POST /committee/units/{propertyId}/people | owner | owner/change | owner/remove | tenant | tenant/move-out
/// MMC bill yahan nahi banta - sirf log (owner / tenant) ka kaam.
/// Purana backend (people API nahi) -> kuch nahi dikhta, onLoaded(false), purana Move Out chalta rahe.
class UnitPeopleSection extends ConsumerStatefulWidget {
  final String propertyId;
  final ValueChanged<bool> onLoaded;
  final VoidCallback onChanged;

  const UnitPeopleSection({
    super.key,
    required this.propertyId,
    required this.onLoaded,
    required this.onChanged,
  });

  @override
  ConsumerState<UnitPeopleSection> createState() => UnitPeopleSectionState();
}

class UnitPeopleSectionState extends ConsumerState<UnitPeopleSection> {
  Map<String, dynamic>? data;
  bool loading = true;

  static const _green = Color(0xFF2E7D32);
  static const _orange = Color(0xFFE65100);
  static const _red = Color(0xFFDC2626);

  @override
  void initState() {
    super.initState();
    // Frame ke baad - parent ka setState build ke beech na ho
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  @override
  void didUpdateWidget(covariant UnitPeopleSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.propertyId != widget.propertyId) {
      WidgetsBinding.instance.addPostFrameCallback((_) => load());
    }
  }

  Future<void> load() async {
    if (!RegExp(r'^\d+$').hasMatch(widget.propertyId)) {
      _setData(null);
      return;
    }
    try {
      final res = await ref
          .read(authServiceProvider)
          .getUnitPeople(id: widget.propertyId);
      final d = res["data"];
      _setData(
        res["status"] == true && d is Map ? Map<String, dynamic>.from(d) : null,
      );
    } catch (e) {
      log("unit people: $e");
      _setData(null);
    }
  }

  void _setData(Map<String, dynamic>? d) {
    if (!mounted) return;
    setState(() {
      data = d;
      loading = false;
    });
    widget.onLoaded(d != null);
  }

  Map<String, dynamic> get _actions {
    final a = data?["actions"];
    return a is Map ? Map<String, dynamic>.from(a) : {};
  }

  bool get canAddOwner => _actions["add_owner"] == true;

  Map<String, dynamic>? _map(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : null;

  Future<bool> _run(
    String action,
    Map<String, dynamic> body,
    String okMsg,
  ) async {
    try {
      final res = await ref
          .read(authServiceProvider)
          .unitPeopleAction(id: widget.propertyId, action: action, body: body);
      if (res["status"] == false) {
        showErrorSnackBar(
          (res["message"] ?? "Something went wrong").toString(),
        );
        return false;
      }
      showSuccessSnackBar((res["message"] ?? okMsg).toString());
      await load();
      widget.onChanged();
      return true;
    } catch (e) {
      // Server ka message dio interceptor dikha deta hai
      log("unit people action $action: $e");
      return false;
    }
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    if (loading || data == null) return const SizedBox.shrink();
    final d = data!;
    final owner = _map(d["owner"]);
    final tenant = _map(d["tenant"]);
    final payer = _map(d["mmc_payer"]);
    final note = (d["note"] ?? "").toString();
    final a = _actions;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 16.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: const Color.fromRGBO(16, 28, 22, 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Owner & Tenant",
                  style: GoogleFonts.outfit(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.heading,
                  ),
                ),
              ),
              _chip((d["living"] ?? "").toString(), const Color(0xFF475569)),
            ],
          ),
          SizedBox(height: 8.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: payer == null
                  ? const Color(0xFFF1F5F9)
                  : const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(6.r),
            ),
            child: Text(
              "${d["mmc_payer_text"] ?? ""}\nSociety rule: ${d["payer_rule"] ?? ""}",
              style: GoogleFonts.outfit(
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w500,
                color: payer == null ? const Color(0xFF475569) : _green,
                height: 1.35,
              ),
            ),
          ),
          if (note.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Text(
              note,
              style: GoogleFonts.outfit(
                fontSize: 12.5.sp,
                color: const Color(0xFF9A3412),
                height: 1.35,
              ),
            ),
          ],
          SizedBox(height: 12.h),
          _personTile("Owner", owner, _green, d["owner_dues"]),
          SizedBox(height: 10.h),
          _personTile("Tenant", tenant, _orange, d["tenant_dues"]),
          SizedBox(height: 12.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              if (a["add_owner"] == true)
                _btn(
                  "Add Owner",
                  Icons.person_add_alt_1,
                  AppColors.heading,
                  filled: true,
                  onTap: () => openPersonForm("owner"),
                ),
              if (a["add_tenant"] == true)
                _btn(
                  "Add Tenant",
                  Icons.person_add_alt,
                  _orange,
                  filled: true,
                  onTap: () => openPersonForm("tenant"),
                ),
              if (a["move_out_tenant"] == true)
                _btn(
                  "Move Out Tenant",
                  Icons.logout,
                  _red,
                  onTap: () => _moveOutTenant(tenant, d),
                ),
              if (a["change_owner"] == true)
                _btn(
                  "Change Owner",
                  Icons.swap_horiz,
                  AppColors.heading,
                  onTap: () => openPersonForm("change"),
                ),
              if (a["remove_owner"] == true)
                _btn(
                  "Remove Owner",
                  Icons.person_remove_outlined,
                  _red,
                  onTap: () => _removeOwner(owner, d),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color c) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        text,
        style: GoogleFonts.outfit(
          fontSize: 11.sp,
          fontWeight: FontWeight.w600,
          color: c,
        ),
      ),
    );
  }

  Widget _personTile(
    String role,
    Map<String, dynamic>? p,
    Color c,
    dynamic dues,
  ) {
    final duesMap = _map(dues);
    final dueCount = int.tryParse("${duesMap?["count"] ?? 0}") ?? 0;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: c.withValues(alpha: 0.3)),
        color: c.withValues(alpha: 0.04),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            role == "Owner"
                ? Icons.verified_user_outlined
                : Icons.badge_outlined,
            color: c,
            size: 20.sp,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role.toUpperCase(),
                  style: GoogleFonts.outfit(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: c,
                    letterSpacing: 0.4,
                  ),
                ),
                SizedBox(height: 2.h),
                if (p == null)
                  Text(
                    role == "Owner" ? "Not added" : "No tenant",
                    style: GoogleFonts.outfit(
                      fontSize: 14.sp,
                      color: const Color(0xFF64748B),
                    ),
                  )
                else ...[
                  Text(
                    (p["name"] ?? "-").toString(),
                    style: GoogleFonts.outfit(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.heading,
                    ),
                  ),
                  Text(
                    [
                      (p["phone"] ?? "").toString(),
                      if ((p["email"] ?? "").toString().isNotEmpty)
                        p["email"].toString(),
                    ].where((s) => s.isNotEmpty).join("  •  "),
                    style: GoogleFonts.outfit(
                      fontSize: 12.5.sp,
                      color: const Color(0xFF475569),
                    ),
                  ),
                  if (role == "Owner")
                    Text(
                      p["lives_here"] == true
                          ? "Lives in this flat"
                          : "Does not live here",
                      style: GoogleFonts.outfit(
                        fontSize: 12.sp,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  if (dueCount > 0)
                    Padding(
                      padding: EdgeInsets.only(top: 3.h),
                      child: Text(
                        "Pending MMC: ${duesMap?["amount_display"] ?? ""} ($dueCount bill${dueCount > 1 ? "s" : ""})",
                        style: GoogleFonts.outfit(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: _red,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _btn(
    String label,
    IconData icon,
    Color c, {
    bool filled = false,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
        decoration: BoxDecoration(
          color: filled ? c : Colors.white,
          borderRadius: BorderRadius.circular(6.r),
          border: Border.all(color: filled ? c : c.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16.sp, color: filled ? Colors.white : c),
            SizedBox(width: 6.w),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: filled ? Colors.white : c,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------ Add / Change person form

  /// type: "owner" (Add Owner) | "tenant" (Add Tenant) | "change" (Change Owner)
  void openPersonForm(String type) {
    final name = TextEditingController();
    final phone = TextEditingController();
    final email = TextEditingController();
    final pass = TextEditingController();
    final confirm = TextEditingController();
    final vehicle = TextEditingController();
    bool livesHere = type == "owner";
    bool saving = false;
    final hasTenant = data?["tenant"] is Map;
    final title = type == "tenant"
        ? "Add Tenant"
        : type == "change"
        ? "Change Owner"
        : "Add Owner";
    final hint = type == "tenant"
        ? "Tenant gets a separate login. Owner stays the same."
        : type == "change"
        ? "Use when the flat is sold. The old owner's pending MMC stays with the old owner. Create the new owner's first MMC bill from the website, then it continues automatically."
        : "Every flat must have an owner. Without an owner the flat is vacant and no MMC is created.";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.scaffoldBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      builder: (sCtx) {
        return StatefulBuilder(
          builder: (sCtx, setS) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20.w,
                right: 20.w,
                top: 16.h,
                bottom: MediaQuery.of(sCtx).viewInsets.bottom + 20.h,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: GoogleFonts.outfit(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.heading,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sCtx),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    Text(
                      hint,
                      style: GoogleFonts.outfit(
                        fontSize: 12.5.sp,
                        color: const Color(0xFF64748B),
                        height: 1.35,
                      ),
                    ),
                    SizedBox(height: 14.h),
                    _field("Full Name *", name, "Enter full name"),
                    _field(
                      "Mobile Number *",
                      phone,
                      "10 digit mobile number",
                      keyboard: TextInputType.phone,
                    ),
                    _field(
                      "Email (optional)",
                      email,
                      "Enter email",
                      keyboard: TextInputType.emailAddress,
                    ),
                    _field(
                      "Password *",
                      pass,
                      "Min 6 characters",
                      obscure: true,
                    ),
                    _field(
                      "Confirm Password *",
                      confirm,
                      "Re-enter password",
                      obscure: true,
                    ),
                    _field(
                      "Vehicle Number (optional)",
                      vehicle,
                      "Enter vehicle number",
                    ),
                    if (type != "tenant")
                      CheckboxListTile(
                        value: livesHere,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.heading,
                        onChanged: (type == "change" && hasTenant)
                            ? null
                            : (v) => setS(() => livesHere = v ?? false),
                        title: Text(
                          (type == "change" && hasTenant)
                              ? "Owner lives in this flat (not possible - tenant lives here)"
                              : "Owner lives in this flat",
                          style: GoogleFonts.outfit(
                            fontSize: 14.sp,
                            color: AppColors.heading,
                          ),
                        ),
                      ),
                    SizedBox(height: 10.h),
                    SizedBox(
                      width: double.infinity,
                      height: 50.h,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.heading,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                        ),
                        onPressed: saving
                            ? null
                            : () async {
                                final err = _checkPerson(
                                  name.text,
                                  phone.text,
                                  email.text,
                                  pass.text,
                                  confirm.text,
                                );
                                if (err != null) {
                                  showErrorSnackBar(err);
                                  return;
                                }
                                setS(() => saving = true);
                                final body = <String, dynamic>{
                                  "name": name.text.trim(),
                                  "phone": phone.text.trim(),
                                  if (email.text.trim().isNotEmpty)
                                    "email": email.text.trim(),
                                  "password": pass.text,
                                  "confirm_password": confirm.text,
                                  if (vehicle.text.trim().isNotEmpty)
                                    "vehicle_number": vehicle.text
                                        .trim()
                                        .toUpperCase(),
                                  if (type != "tenant")
                                    "lives_here":
                                        (type == "change" && hasTenant)
                                        ? false
                                        : livesHere,
                                };
                                final action = type == "tenant"
                                    ? "tenant"
                                    : type == "change"
                                    ? "owner/change"
                                    : "owner";
                                final ok = await _run(
                                  action,
                                  body,
                                  "$title done",
                                );
                                if (ok && sCtx.mounted) {
                                  Navigator.pop(sCtx);
                                } else if (sCtx.mounted) {
                                  setS(() => saving = false);
                                }
                              },
                        child: saving
                            ? SizedBox(
                                width: 20.w,
                                height: 20.w,
                                child: const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 1.5,
                                ),
                              )
                            : Text(
                                title,
                                style: GoogleFonts.outfit(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String? _checkPerson(
    String name,
    String phone,
    String email,
    String pass,
    String confirm,
  ) {
    if (name.trim().isEmpty) return "Please enter the name.";
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10) return "Please enter a valid mobile number.";
    final e = email.trim();
    if (e.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
      return "Please enter a valid email.";
    }
    if (pass.length < 6) return "Password must be at least 6 characters.";
    if (pass != confirm) return "Passwords do not match.";
    return null;
  }

  Widget _field(
    String label,
    TextEditingController c,
    String hint, {
    TextInputType? keyboard,
    bool obscure = false,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(6.r),
      borderSide: const BorderSide(
        color: Color.fromRGBO(16, 28, 22, 0.6),
        width: 1.2,
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.heading,
            ),
          ),
          SizedBox(height: 5.h),
          TextField(
            controller: c,
            keyboardType: keyboard,
            obscureText: obscure,
            cursorColor: AppColors.heading,
            style: GoogleFonts.outfit(
              fontSize: 14.sp,
              color: AppColors.heading,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.outfit(
                fontSize: 13.5.sp,
                color: const Color.fromRGBO(16, 28, 22, 0.4),
              ),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12.w,
                vertical: 11.h,
              ),
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(
                  color: AppColors.heading,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------ Move out tenant

  void _moveOutTenant(Map<String, dynamic>? tenant, Map<String, dynamic> d) {
    final dues = _map(d["tenant_dues"]);
    final dueCount = int.tryParse("${dues?["count"] ?? 0}") ?? 0;
    final ownerName = (_map(d["owner"])?["name"] ?? "owner").toString();
    String choice = "keep";
    bool saving = false;

    showDialog(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setD) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            "Move Out Tenant",
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w600,
              color: AppColors.heading,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${tenant?["name"] ?? "Tenant"} will be moved out. From now on MMC of this flat goes to the owner ($ownerName).",
                style: GoogleFonts.outfit(fontSize: 14.sp, height: 1.35),
              ),
              if (dueCount > 0) ...[
                SizedBox(height: 12.h),
                Text(
                  "Tenant has pending MMC: ${dues?["amount_display"] ?? ""} ($dueCount bill${dueCount > 1 ? "s" : ""}). What to do?",
                  style: GoogleFonts.outfit(
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w600,
                    color: _red,
                  ),
                ),
                SizedBox(height: 6.h),
                _option(
                  "Keep with tenant",
                  choice == "keep",
                  () => setD(() => choice = "keep"),
                ),
                _option(
                  "Move to owner ($ownerName)",
                  choice == "owner",
                  () => setD(() => choice = "owner"),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dCtx),
              child: Text(
                "Cancel",
                style: GoogleFonts.outfit(color: AppColors.heading),
              ),
            ),
            TextButton(
              onPressed: saving
                  ? null
                  : () async {
                      setD(() => saving = true);
                      final ok = await _run("tenant/move-out", {
                        if (dueCount > 0) "dues": choice,
                      }, "Tenant moved out");
                      if (ok && dCtx.mounted) {
                        Navigator.pop(dCtx);
                      } else if (dCtx.mounted) {
                        setD(() => saving = false);
                      }
                    },
              child: Text(
                saving ? "Please wait..." : "Confirm Move Out",
                style: GoogleFonts.outfit(
                  color: _red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(String text, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 6.h),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20.sp,
              color: AppColors.heading,
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(text, style: GoogleFonts.outfit(fontSize: 14.sp)),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------ Remove owner

  void _removeOwner(Map<String, dynamic>? owner, Map<String, dynamic> d) {
    final dues = _map(d["owner_dues"]);
    final dueCount = int.tryParse("${dues?["count"] ?? 0}") ?? 0;
    bool saving = false;

    showDialog(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setD) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            "Remove Owner",
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w600,
              color: AppColors.heading,
            ),
          ),
          content: Text(
            "${owner?["name"] ?? "Owner"} will be removed and the flat becomes vacant (no MMC)."
            "${dueCount > 0 ? "\n\nOwner still has pending MMC: ${dues?["amount_display"] ?? ""} ($dueCount bill${dueCount > 1 ? "s" : ""}). It stays in the owner's name." : ""}"
            "\n\nIf the flat was sold, use \"Change Owner\" instead.",
            style: GoogleFonts.outfit(fontSize: 14.sp, height: 1.35),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dCtx),
              child: Text(
                "Cancel",
                style: GoogleFonts.outfit(color: AppColors.heading),
              ),
            ),
            TextButton(
              onPressed: saving
                  ? null
                  : () async {
                      setD(() => saving = true);
                      final ok = await _run("owner/remove", {
                        if (dueCount > 0) "confirm_pending_dues": true,
                      }, "Owner removed");
                      if (ok && dCtx.mounted) {
                        Navigator.pop(dCtx);
                      } else if (dCtx.mounted) {
                        setD(() => saving = false);
                      }
                    },
              child: Text(
                saving ? "Please wait..." : "Remove Owner",
                style: GoogleFonts.outfit(
                  color: _red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
