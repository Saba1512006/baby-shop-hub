// lib/screens/checkout_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import 'address_screen.dart';
import 'payment_methods_screen.dart';
import './orders/order_confirmation_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final double total;
  final bool shouldClearCart;

  const CheckoutScreen({
    super.key,
    required this.items,
    required this.total,
    this.shouldClearCart = true,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  int step = 0;

  int? selectedAddressIndex;
  int? selectedPaymentIndex;
  bool loading = false;

  Future<void> _refreshUser() async {
    final auth = context.read<AuthProvider>();
    if (auth.firebaseUser != null) {
      await auth.loadUser(auth.firebaseUser!.uid);
    }
  }

  Future<void> _placeOrderAndPay(
    Map<String, dynamic> address,
    Map<String, dynamic> payment,
  ) async {
    setState(() => loading = true);

    try {
      final auth = context.read<AuthProvider>();
      final cart = context.read<CartProvider>();
      final uid = auth.firebaseUser!.uid;

      // FINAL PAYMENT LOGIC
      Map<String, dynamic> paymentInfo;

      if (selectedPaymentIndex == 999) {
        paymentInfo = {
          "type": "cod",
          "label": "Cash on Delivery",
          "paid": false,
        };
      } else {
        paymentInfo = {...payment, "paid": true};
      }

      final ref = FirebaseFirestore.instance.collection('orders').doc();

      final orderData = {
        "userId": uid,
        "items": widget.items,
        "total": widget.total,
        "address": address,
        "payment": paymentInfo,
        "status": "Pending",
        "createdAt": FieldValue.serverTimestamp(),
        "amountDue": paymentInfo["paid"] ? 0 : widget.total,
      };

      await ref.set(orderData);

      for (final it in widget.items) {
        final prodRef = FirebaseFirestore.instance
            .collection('products')
            .doc(it['id']);
        final qty = (it['qty'] as int);

        await FirebaseFirestore.instance.runTransaction((txn) async {
          final snap = await txn.get(prodRef);
          if (!snap.exists) return;

          final current = (snap.data()?['stock'] ?? 0) as int;
          final newStock = current - qty;

          txn.update(prodRef, {'stock': newStock < 0 ? 0 : newStock});
        });
      }

      if (widget.shouldClearCart) {
        final productIds = widget.items.map((e) => e['id'] as String).toList();
        await cart.removeItems(productIds);
      }

      setState(() => loading = false);

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderConfirmationScreen(
            orderId: ref.id,
            date: DateTime.now(),
            total: widget.total,
          ),
        ),
      );
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Order failed: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.appUser;

    final addresses = user?.addressList ?? [];
    final payments = user?.paymentMethods ?? [];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (selectedAddressIndex == null && addresses.isNotEmpty) {
        final idx = addresses.indexWhere((a) => a['isDefault'] == true);
        setState(() => selectedAddressIndex = (idx >= 0 ? idx : 0));
      }
      if (selectedPaymentIndex == null && payments.isNotEmpty) {
        final idx = payments.indexWhere((p) => p['isDefault'] == true);
        setState(() => selectedPaymentIndex = (idx >= 0 ? idx : 0));
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Checkout",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                _stepCircle(0, "Address"),
                const SizedBox(width: 8),
                _stepConnector(),
                const SizedBox(width: 8),
                _stepCircle(1, "Payment"),
                const SizedBox(width: 8),
                _stepConnector(),
                const SizedBox(width: 8),
                _stepCircle(2, "Confirm"),
              ],
            ),
            const SizedBox(height: 14),

            Expanded(
              child: IndexedStack(
                index: step,
                children: [
                  _addressStep(addresses),
                  _paymentStep(payments),
                  _confirmStep(addresses, payments),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _bottomNavBar(addresses, payments),
    );
  }

  Widget _row(String key, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$key: ",
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 15, color: Colors.black87),
          ),
        ),
      ],
    );
  }

  // Step Circle
  Widget _stepCircle(int i, String label) {
    final active = i == step;
    return Column(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: active ? Colors.blue : Colors.grey.shade300,
          child: Text(
            "${i + 1}",
            style: TextStyle(
              color: active ? Colors.white : Colors.black87,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _stepConnector() =>
      Container(width: 38, height: 2, color: Colors.grey.shade300);

  // ---------------------------
  // ADDRESS STEP
  // ---------------------------

  Widget _addressStep(List addresses) {
    if (addresses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.location_off, size: 40, color: Colors.blue),
            ),
            const SizedBox(height: 16),
            const Text(
              "No saved addresses",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              "Add an address to continue checkout",
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddressScreen()),
                );
                await _refreshUser();
                setState(() {});
              },
              icon: const Icon(Icons.add),
              label: const Text("Add New Address"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Select Delivery Address",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),

          ...List.generate(addresses.length, (i) {
            final a = Map<String, dynamic>.from(addresses[i]);
            final isSelected = selectedAddressIndex == i;

            return GestureDetector(
              onTap: () => setState(() => selectedAddressIndex = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.blue.shade50 : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? Colors.blue : Colors.transparent,
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Radio Circle
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.blue : Colors.grey.shade400,
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? Center(
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 16),

                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  a["name"] ?? "Unknown",
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  a["title"] ?? "Home",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? Colors.blue
                                        : Colors.grey.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "${a["details"] ?? ""}, ${a["city"] ?? ""}",
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.phone_rounded,
                                size: 14,
                                color: Colors.grey.shade500,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                a["phone"] ?? "",
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddressScreen()),
                );
                await _refreshUser();
                setState(() {});
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text("Add New Address"),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(color: Colors.grey.shade300),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                foregroundColor: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------
  // PAYMENT STEP
  // ---------------------------

  Widget _paymentStep(List payments) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Select Payment Method",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),

          // --------------------------
          // SHOW MESSAGE WHEN EMPTY
          // --------------------------
          if (payments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.credit_card_off,
                        size: 40, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    Text(
                      "No saved cards",
                      style: TextStyle(
                          fontSize: 16, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ),

          // --------------------------
          // PAYMENTS LIST
          // --------------------------
          ...List.generate(payments.length, (i) {
            final p = Map<String, dynamic>.from(payments[i]);
            final isSelected = selectedPaymentIndex == i;
            final label =
                p["label"] ??
                (p["last4"] != null ? "Card •••• ${p["last4"]}" : "Card");

            return GestureDetector(
              onTap: () => setState(() => selectedPaymentIndex = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.blue.shade50 : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? Colors.blue : Colors.transparent,
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Radio Circle
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.blue : Colors.grey.shade400,
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? Center(
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 16),

                    // Icon
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.credit_card_rounded,
                        color: isSelected ? Colors.blue : Colors.grey.shade700,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                          ),
                          if (p["type"] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                p["type"],
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

          // --------------------------
          // COD OPTION
          // --------------------------
          GestureDetector(
            onTap: () => setState(() => selectedPaymentIndex = 999),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: selectedPaymentIndex == 999
                    ? Colors.green.shade50
                    : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selectedPaymentIndex == 999
                      ? Colors.green
                      : Colors.transparent,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Radio Circle
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selectedPaymentIndex == 999
                            ? Colors.green
                            : Colors.grey.shade400,
                        width: 2,
                      ),
                    ),
                    child: selectedPaymentIndex == 999
                        ? Center(
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 16),

                  // Icon
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: selectedPaymentIndex == 999
                          ? Colors.white
                          : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.money_rounded,
                      color: selectedPaymentIndex == 999
                          ? Colors.green
                          : Colors.grey.shade700,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Cash on Delivery",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            "Pay when order arrives",
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PaymentMethodsScreen()),
                );
                await _refreshUser();
                setState(() {});
              },
              icon: const Icon(Icons.credit_card),
              label: const Text("Manage / Add Cards"),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(color: Colors.grey.shade300),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                foregroundColor: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------
  // CONFIRM STEP
  // ---------------------------

  Widget _confirmStep(List addresses, List payments) {
    if (selectedAddressIndex == null || selectedPaymentIndex == null) {
      return const SizedBox();
    }

    final addr = addresses[selectedAddressIndex!];
    final pay = selectedPaymentIndex == 999
        ? {"label": "Cash on Delivery", "type": "Pay on Arrival"}
        : payments[selectedPaymentIndex!];

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ------------------
          // ORDER SUMMARY
          // ------------------
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Order Summary",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                ...widget.items.map((it) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            image: it['imageUrl'] != null
                                ? DecorationImage(
                                    image: NetworkImage(it['imageUrl']),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                it['name'],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                "x${it['qty']}",
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          "Rs ${NumberFormat('#,###').format(it['price'])}",
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Total Amount",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                    Text(
                      "Rs ${NumberFormat('#,###').format(widget.total)}",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ------------------
          // DELIVER TO
          // ------------------
          const Text(
            "Deliver To",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: Colors.blue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            addr['name'],
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              addr['title'] ?? "Home",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${addr['details']}, ${addr['city']}",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        addr['phone'],
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ------------------
          // PAYMENT METHOD
          // ------------------
          const Text(
            "Payment Method",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    selectedPaymentIndex == 999
                        ? Icons.payments_rounded
                        : Icons.credit_card_rounded,
                    color: Colors.green,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pay['label'] ?? "Payment",
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    if (pay['type'] != null)
                      Text(
                        pay['type'],
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 40),

          // ------------------
          // PAY BUTTON
          // ------------------
          loading
              ? const Center(child: CircularProgressIndicator())
              : SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () async {
                      final addrMap = Map<String, dynamic>.from(
                        addresses[selectedAddressIndex!],
                      );

                      Map<String, dynamic> pm;
                      if (selectedPaymentIndex == 999) {
                        pm = {
                          "type": "cod",
                          "label": "Cash on Delivery",
                          "paid": false,
                        };
                      } else {
                        pm = Map<String, dynamic>.from(
                          payments[selectedPaymentIndex!],
                        );
                        pm["paid"] = true;
                      }

                      await _placeOrderAndPay(addrMap, pm);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shadowColor: Colors.black26,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      selectedPaymentIndex == 999
                          ? "Place Order"
                          : "Pay & Place Order",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  // ---------------------------
  // BOTTOM NAV
  // ---------------------------

  Widget _bottomNavBar(List addresses, List payments) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          if (step > 0)
            TextButton(
              onPressed: () => setState(() => step--),
              child: const Text("Back"),
            ),
          const Spacer(),
          if (step < 2)
            FilledButton(
              onPressed: () {
                if (step == 0 && selectedAddressIndex == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Please select or add an address"),
                    ),
                  );
                  return;
                }
                if (step == 1 && selectedPaymentIndex == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Please select a payment method"),
                    ),
                  );
                  return;
                }
                setState(() => step++);
              },
              child: Text(step == 1 ? "Review" : "Next"),
            ),
        ],
      ),
    );
  }
}
