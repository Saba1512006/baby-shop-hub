// lib/screens/payment_methods_screen.dart
import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cardCtrl = TextEditingController();
  final _expiryCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();

  bool _saving = false;

  @override
  void dispose() {
    _cardCtrl.dispose();
    _expiryCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  // VALIDATIONS
  String? _validateCard(String? v) {
    if (v == null || v.trim().isEmpty) return "Required";
    final digits = v.replaceAll(RegExp(r'\s+'), '');
    if (!RegExp(r'^\d{16}$').hasMatch(digits))
      return "Enter 16 digit card number";
    return null;
  }

  String? _validateExpiry(String? v) {
    if (v == null || v.trim().isEmpty) return "Required";

    if (!RegExp(r'^(0[1-9]|1[0-2])\/\d{2}$').hasMatch(v)) {
      return "Expiry must be MM/YY";
    }

    final parts = v.split('/');
    final mm = int.parse(parts[0]);
    final yy = 2000 + int.parse(parts[1]);

    final now = DateTime.now();
    final exp = DateTime(yy, mm + 1, 0);

    // Past expiry
    if (exp.isBefore(DateTime(now.year, now.month, 1))) {
      return "Card expired";
    }

    // Max 5-year future limit
    final max = DateTime(now.year + 5, now.month, 1);
    if (exp.isAfter(max)) {
      return "cannot more than 5 years ahead";
    }

    return null;
  }

  String? _validateCvv(String? v) {
    if (v == null || v.trim().isEmpty) return "Required";
    if (!RegExp(r'^\d{3}$').hasMatch(v.trim())) return "Enter 3 digit CVV";
    return null;
  }

  // SAVE CARD
  Future<void> _addCard() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final auth = context.read<AuthProvider>();
      final user = auth.appUser!;

      final cardNum = _cardCtrl.text.replaceAll(RegExp(r'\s+'), '');
      final last4 = cardNum.substring(cardNum.length - 4);

      // HASH
      final bytes = utf8.encode(cardNum);
      final cardHash = sha256.convert(bytes).toString();

      final newPm = {
        "type": "card",
        "cardHash": cardHash,
        "last4": last4,
        "expiry": _expiryCtrl.text.trim(),
        "isDefault": user.paymentMethods.isEmpty,
      };

      final updated = [...user.paymentMethods];
      updated.add(newPm);

      await auth.updateProfile({"paymentMethods": updated});
      if (mounted) Navigator.pop(context);
    } finally {
      setState(() => _saving = false);
    }
  }

  Future<void> _showAddCardDialog() async {
    final auth = context.read<AuthProvider>();

    if (auth.appUser!.paymentMethods.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You can save only 3 cards")),
      );
      return;
    }

    _cardCtrl.clear();
    _expiryCtrl.clear();
    _cvvCtrl.clear();

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return Dialog(
          backgroundColor: const Color(0xFFF4F7FC),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 40,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Add Card",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 22),

                  // CARD NUMBER
                  TextFormField(
                    controller: _cardCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Card Number",
                      hintText: "1234 5678 9012 3456",
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: _validateCard,
                    maxLength: 19,
                    onChanged: (v) {
                      final digits = v.replaceAll(RegExp(r'\D'), '');
                      final parts = <String>[];
                      for (var i = 0; i < digits.length; i += 4) {
                        parts.add(
                          digits.substring(
                            i,
                            i + 4 > digits.length ? digits.length : i + 4,
                          ),
                        );
                      }
                      final formatted = parts.join(' ');
                      if (formatted != v) {
                        _cardCtrl.value = TextEditingValue(
                          text: formatted,
                          selection: TextSelection.collapsed(
                            offset: formatted.length,
                          ),
                        );
                      }
                    },
                  ),

                  const SizedBox(height: 16),

                  // EXPIRY + CVV
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _expiryCtrl,
                          decoration: InputDecoration(
                            labelText: "Expiry (MM/YY)",
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          validator: _validateExpiry,
                          maxLength: 5,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9/]'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v.length == 2 &&
                                !_expiryCtrl.text.contains('/')) {
                              _expiryCtrl.text = "$v/";
                              _expiryCtrl.selection = TextSelection.collapsed(
                                offset: _expiryCtrl.text.length,
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: TextFormField(
                          controller: _cvvCtrl,
                          decoration: InputDecoration(
                            labelText: "CVV",
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          validator: _validateCvv,
                          obscureText: true,
                          maxLength: 3,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),

                  // BUTTON ROW
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "Cancel",
                          style: TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // PREMIUM ADD CARD BUTTON
                      ElevatedButton(
                        onPressed: _saving ? null : _addCard,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDCEBFF),
                          foregroundColor: const Color(0xFF0A2A47),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 26,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                          elevation: 0,
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF0A2A47),
                                ),
                              )
                            : const Text(
                                "Add Card",
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // DELETE
  Future<void> _deletePayment(int index) async {
    final auth = context.read<AuthProvider>();
    final updated = [...auth.appUser!.paymentMethods];
    updated.removeAt(index);
    await auth.updateProfile({"paymentMethods": updated});
  }

  // SET DEFAULT
  Future<void> _setDefault(int idx) async {
    final auth = context.read<AuthProvider>();
    final updated = auth.appUser!.paymentMethods
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    for (var i = 0; i < updated.length; i++) {
      updated[i]['isDefault'] = (i == idx);
    }
    await auth.updateProfile({"paymentMethods": updated});
  }

  // ===========================
  // UI (MATCHES ADDRESS PAGE EXACTLY)
  // ===========================
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().appUser;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Payment Methods"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xffdbeafe),
        foregroundColor: Colors.black87,
        icon: const Icon(Icons.add),
        label: const Text(
          "Add Payment Method",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        onPressed: _showAddCardDialog,
      ),

      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Saved payment methods",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  user.paymentMethods.isEmpty
                      ? const Expanded(
                          child: Center(
                            child: Text(
                              "No saved payment methods",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                        )
                      : Expanded(
                          child: ListView.builder(
                            itemCount: user.paymentMethods.length,
                            itemBuilder: (_, i) {
                              final pm = user.paymentMethods[i];
                              final label = "Card •••• ${pm["last4"]}";
                              final isDefault = pm["isDefault"] == true;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black12.withOpacity(0.05),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),

                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            label,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (isDefault)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.blue.shade50,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              "Default",
                                              style: TextStyle(
                                                color: Colors.blue.shade700,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),

                                    const SizedBox(height: 4),
                                    Text(
                                      "Expiry: ${pm['expiry']}",
                                      style: const TextStyle(
                                        color: Colors.black87,
                                      ),
                                    ),

                                    const SizedBox(height: 16),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        TextButton(
                                          onPressed: isDefault
                                              ? null
                                              : () => _setDefault(i),
                                          child: Text(
                                            isDefault
                                                ? "Default"
                                                : "Set as Default",
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: isDefault
                                                  ? Colors.grey
                                                  : Colors.blue.shade700,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete,
                                            color: Colors.red,
                                          ),
                                          onPressed: () => _deletePayment(i),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                ],
              ),
            ),
    );
  }
}
