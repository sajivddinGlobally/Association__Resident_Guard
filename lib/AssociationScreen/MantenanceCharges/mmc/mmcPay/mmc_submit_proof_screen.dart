import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import 'mmc_pay_api.dart';

/// SUBMIT PAYMENT DETAILS (Figma "Submit payment proof", screenshot nahi - client ka faisla):
/// Transaction ID / UTR · Amount paid · Payment date · Payment method -> Association verify karegi.
/// Pop result: submission id (success) ya null.
class MmcSubmitProofScreen extends StatefulWidget {
  final Map<String, dynamic> bill;
  const MmcSubmitProofScreen({super.key, required this.bill});

  @override
  State<MmcSubmitProofScreen> createState() => _MmcSubmitProofScreenState();
}

class _MmcSubmitProofScreenState extends State<MmcSubmitProofScreen> {
  final _txnCtrl = TextEditingController();
  late final TextEditingController _amountCtrl;
  DateTime _date = DateTime.now();
  late String _method;
  bool _saving = false;
  String? _txnError;
  String? _amountError;
  String? _formError;

  List<String> get _methods {
    final m = (widget.bill['payment_methods'] is List)
        ? (widget.bill['payment_methods'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];
    return m.isEmpty ? const ['UPI QR', 'UPI ID', 'Bank Transfer'] : m;
  }

  num get _balance => mmcNum(widget.bill['balance']);

  @override
  void initState() {
    super.initState();
    _method = _methods.first;
    final b = _balance;
    _amountCtrl = TextEditingController(text: b == b.roundToDouble() ? b.toInt().toString() : b.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _txnCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(now.year - 1, now.month, now.day),
      lastDate: now,
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(colorScheme: const ColorScheme.light(primary: MmcUi.dark)),
        child: child!,
      ),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  bool _validate() {
    String? txnErr;
    String? amtErr;
    final key = _txnCtrl.text.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (key.length < 6 || key.length > 40) {
      txnErr = 'Please enter a valid Transaction ID / UTR (6 to 40 letters or digits).';
    }
    final amt = num.tryParse(_amountCtrl.text.trim());
    if (amt == null || amt < 1) {
      amtErr = 'Please enter the amount you paid.';
    } else if (amt > _balance + 0.009) {
      amtErr = 'Amount cannot be more than the pending ${mmcStr(widget.bill['formatted_balance'])}.';
    }
    setState(() {
      _txnError = txnErr;
      _amountError = amtErr;
      _formError = null;
    });
    return txnErr == null && amtErr == null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_validate()) return;
    final id = mmcInt(widget.bill['id']);
    if (id == null) return;
    setState(() => _saving = true);
    try {
      final res = await MmcPayApi.instance.submit(
        id,
        transactionId: _txnCtrl.text.trim(),
        amount: num.parse(_amountCtrl.text.trim()),
        paymentDate: DateFormat('yyyy-MM-dd').format(_date),
        paymentMethod: _method,
      );
      if (!mounted) return;
      mmcSnack(context, mmcStr(res['message'], 'Payment details submitted.'));
      Navigator.pop(context, mmcInt(mmcMap(res['submission'])['id']));
    } on MmcApiException catch (e) {
      if (!mounted) return;
      final f = e.fieldErrors;
      String? first(String k) => f[k] is List && (f[k] as List).isNotEmpty ? (f[k] as List).first.toString() : null;
      setState(() {
        _txnError = first('transaction_id');
        _amountError = first('amount');
        _formError = (_txnError == null && _amountError == null) ? e.message : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _formError = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec({String? hint, String? error, Widget? suffix}) => InputDecoration(
        hintText: hint,
        errorText: error,
        errorMaxLines: 3,
        filled: true,
        fillColor: Colors.white,
        suffixIcon: suffix,
        contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r), borderSide: const BorderSide(color: MmcUi.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r), borderSide: const BorderSide(color: MmcUi.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r), borderSide: const BorderSide(color: MmcUi.dark, width: 1.4)),
      );

  Widget _label(String t, {bool required = false}) => Padding(
        padding: EdgeInsets.only(bottom: 6.h, top: 14.h),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: t, style: MmcUi.t(14, weight: FontWeight.w600)),
          if (required) TextSpan(text: ' *', style: MmcUi.t(14, weight: FontWeight.w600, color: MmcUi.red)),
        ])),
      );

  @override
  Widget build(BuildContext context) {
    final b = widget.bill;
    return Scaffold(
      backgroundColor: MmcUi.cream,
      appBar: mmcAppBar(context, 'Submit payment details'),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 24.h),
          children: [
            Text('Bill ${mmcStr(b['bill_no'])} · ${mmcStr(b['month_year'])} · Pending ${mmcStr(b['formatted_balance'])}',
                style: MmcUi.t(13, color: MmcUi.muted)),
            if (_formError != null) ...[
              SizedBox(height: 12.h),
              MmcCard(
                color: MmcUi.redBg,
                borderColor: MmcUi.redBg,
                child: Text(_formError!, style: MmcUi.t(13, color: MmcUi.red)),
              ),
            ],
            _label('Transaction ID / UTR number', required: true),
            TextField(
              controller: _txnCtrl,
              textCapitalization: TextCapitalization.characters,
              maxLength: 40,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 \-]'))],
              decoration: _dec(hint: 'e.g. 412398765012', error: _txnError).copyWith(counterText: ''),
              onChanged: (_) {
                if (_txnError != null) setState(() => _txnError = null);
              },
            ),
            _label('Amount paid (₹)', required: true),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: _dec(error: _amountError),
              onChanged: (_) {
                if (_amountError != null) setState(() => _amountError = null);
              },
            ),
            Padding(
              padding: EdgeInsets.only(top: 4.h),
              child: Text('You can pay the full amount or a part. The association verifies the amount received.',
                  style: MmcUi.t(12, color: MmcUi.muted)),
            ),
            _label('Payment date', required: true),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(10.r),
              child: InputDecorator(
                decoration: _dec(suffix: Icon(Icons.calendar_month_rounded, size: 20.sp, color: MmcUi.dark)),
                child: Text(DateFormat('dd MMM yyyy').format(_date), style: MmcUi.t(15)),
              ),
            ),
            _label('Payment method', required: true),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _method,
              isExpanded: true,
              items: _methods.map((m) => DropdownMenuItem(value: m, child: Text(m, style: MmcUi.t(15)))).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _method = v);
              },
              decoration: _dec(),
              icon: Icon(Icons.keyboard_arrow_down_rounded, size: 22.sp, color: MmcUi.dark),
            ),
            SizedBox(height: 18.h),
            MmcCard(
              color: MmcUi.amberBg,
              borderColor: MmcUi.amberBg,
              child: Text(
                'Enter the exact Transaction ID / UTR from your UPI or bank app. Your association will check it in their account and then approve. Wrong details will be rejected.',
                style: MmcUi.t(12.5, color: MmcUi.amber),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
          child: MmcPrimaryButton(label: 'Submit Payment Details', loading: _saving, onPressed: _submit),
        ),
      ),
    );
  }
}
