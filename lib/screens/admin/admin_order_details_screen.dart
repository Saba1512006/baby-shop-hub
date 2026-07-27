import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AdminOrderDetailsScreen extends StatefulWidget {
  final String orderId;
  final Map<String, dynamic> data;

  const AdminOrderDetailsScreen({
    super.key,
    required this.orderId,
    required this.data,
  });

  @override
  State<AdminOrderDetailsScreen> createState() =>
      _AdminOrderDetailsScreenState();
}

class _AdminOrderDetailsScreenState extends State<AdminOrderDetailsScreen> {
  late String _currentStatus;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.data['status'] ?? 'Pending';
  }

  // ---------------------------- Helpers ----------------------------

  String _fmtDate(dynamic ts) {
    if (ts is Timestamp) {
      return DateFormat('yyyy-MM-dd HH:mm').format(ts.toDate());
    }
    if (ts is DateTime) {
      return DateFormat('yyyy-MM-dd HH:mm').format(ts);
    }
    return '—';
  }

  String _money(num v) => NumberFormat.currency(
        locale: 'ur_PK',
        symbol: 'Rs ',
        decimalDigits: 0,
      ).format(v);

  Widget _statusChip(String? status) {
    final s = (status ?? 'Pending');

    Color bg;
    Color text;

    switch (s.toLowerCase()) {
      case 'shipped':
        bg = Colors.blue.shade100;
        text = Colors.blue.shade800;
        break;
      case 'delivered':
        bg = Colors.green.shade100;
        text = Colors.green.shade800;
        break;
      case 'cancelled':
        bg = Colors.red.shade100;
        text = Colors.red.shade800;
        break;
      default:
        bg = Colors.orange.shade100;
        text = Colors.orange.shade800;
    }

    return Chip(
      label: Text(s, style: TextStyle(color: text)),
      backgroundColor: bg,
      side: BorderSide.none,
    );
  }

  Widget _paidChip() {
    return Chip(
      label: const Text(
        "Paid",
        style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
      ),
      backgroundColor: Colors.green.shade100,
      side: BorderSide.none,
    );
  }

  Widget _codChip() {
    return Chip(
      label: const Text(
        "Cash on Delivery",
        style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
      ),
      backgroundColor: Colors.orange.shade100,
      side: BorderSide.none,
    );
  }

  // ---------------------------- Status Logic ----------------------------

  Future<void> _updateStatus(String newStatus) async {
    try {
      final updateData = {
        "status": newStatus,
        "cancelledByName": null,
        "cancelledByRole": null,
      };

      if (newStatus == "Cancelled") {
        updateData["cancelledByRole"] = "Seller";
        updateData["cancelledByName"] = "Seller";
      }

      await FirebaseFirestore.instance
          .collection("orders")
          .doc(widget.orderId)
          .update(updateData);

      setState(() {
        _currentStatus = newStatus;
      });

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Order status updated to $newStatus")));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Error updating status: $e")));
      }
    }
  }

  void _showStatusDialog() {
    showDialog(
      context: context,
      builder: (_) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.edit_note_rounded, color: Colors.blue),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      "Update Status",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _statusOption("Pending", Icons.timer_outlined, Colors.orange),
                _statusOption("Shipped", Icons.local_shipping_outlined, Colors.indigo),
                _statusOption("Delivered", Icons.check_circle_outline, Colors.green),
                _statusOption("Cancelled", Icons.cancel_outlined, Colors.red),
                
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text("Close", style: TextStyle(color: Colors.grey.shade600)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statusOption(String status, IconData icon, Color color) {
    final isCurrent = _currentStatus == status;
    bool enabled = false;

    // Strict Status Logic
    switch (_currentStatus) {
      case 'Pending':
        // Can go to Shipped or Cancelled
        if (status == 'Shipped' || status == 'Cancelled') enabled = true;
        break;
      case 'Shipped':
        // Can go to Delivered or Cancelled
        if (status == 'Delivered' || status == 'Cancelled') enabled = true;
        break;
      // Delivered & Cancelled are final states (already handled by main button, but safe-guard here)
      case 'Delivered':
      case 'Cancelled':
        enabled = false;
        break;
    }

    // Visual State
    final opacity = enabled ? 1.0 : 0.4;
    final bgColor = isCurrent ? color.withOpacity(0.1) : Colors.transparent;
    final textColor = isCurrent ? color : (enabled ? Colors.black87 : Colors.grey);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled
              ? () {
                  Navigator.pop(context);
                  _updateStatus(status);
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(icon, color: enabled ? color : Colors.grey, size: 22, grade: opacity),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    status,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                ),
                if (isCurrent)
                  Icon(Icons.check_circle, color: color, size: 20)
                else if (!enabled)
                  const Icon(Icons.block, color: Colors.grey, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------- BUILD UI ----------------------------

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final createdAt = data['createdAt'];
    final items = (data['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final total = (data['total'] ?? 0) as num;
    final userId = data['userId'] ?? 'Unknown';

    final address = data["address"] ?? {
      "name": "",
      "details": "",
      "city": "",
      "phone": "",
    };

    final payment = data["payment"] ?? {"type": "cod"};
    final isPaid = payment["type"] == "card";
    final isCOD = payment["type"] == "cod";

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        actions: [], // ✔ AppBar icon removed
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // -------------------- Admin Controls Card (unchanged) --------------------
            Card(
              elevation: 2,
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.admin_panel_settings, color: Colors.blue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Admin Controls",
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          Text("Current Status: $_currentStatus"),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: (_currentStatus == "Delivered" ||
                              _currentStatus == "Cancelled")
                          ? null
                          : _showStatusDialog,
                      child: const Text("Update"),
                    )
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // -------------------- Invoice Box --------------------
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4)),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.transparent,
                          child: Image.asset(
                            'assets/images/baby_moon_logo.png',
                            width: 60,
                            height: 60,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text("Order Details",
                                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                            Text("Admin View",
                                style: TextStyle(fontSize: 13, color: Colors.black54)),
                          ],
                        ),
                        const Spacer(),
                        _statusChip(_currentStatus),
                      ],
                    ),

                    const SizedBox(height: 16),
                    const Divider(),

                    // Meta
                    Row(
                      children: [
                        Expanded(
                          child: _MetaTile(
                            title: "Order ID",
                            value: "#${widget.orderId.substring(0, 8).toUpperCase()}",
                          ),
                        ),
                        Expanded(
                          child: _MetaTile(
                            title: "Date",
                            value: _fmtDate(createdAt),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _MetaTile(title: "User ID", value: userId),

                    const SizedBox(height: 14),
                    const Divider(),

                    // Address
                    const Text("Delivery Address",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(address["name"],
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                          const SizedBox(height: 8),
                          _AddressRow(label: "Address", value: address["details"]),
                          const SizedBox(height: 4),
                          _AddressRow(label: "City", value: address["city"]),
                          const SizedBox(height: 4),
                          _AddressRow(label: "Phone", value: address["phone"]),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Divider(),

                    const Text("Items",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),

                    ...items.map((m) => _ItemRow(
                          name: m["name"],
                          qty: m["qty"],
                          price: m["price"],
                          imageUrl: m["imageUrl"],
                          money: _money,
                        )),
                    const Divider(),

                    // -------------------- Payment Chip --------------------
                    Row(
                      children: [
                        const Text("Payment:",
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 10),
                        if (isPaid) _paidChip(),
                        if (isCOD) _codChip(),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // -------------------- Totals --------------------
                    Align(
                      alignment: Alignment.centerRight,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _kv("Subtotal", _money(total)),
                          _kv("Delivery", _money(0)),
                          const SizedBox(height: 6),

                          if (isPaid) ...[
                            _kv("Amount Paid", _money(total)),
                            _kv("Amount Due", _money(0)),
                          ],

                          if (isCOD) ...[
                            _kv("Amount Paid", _money(0)),
                            _kv("Amount Due", _money(total)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("$k: ",
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: Colors.black54)),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

// ---------------------------- UI Widgets ----------------------------

class _MetaTile extends StatelessWidget {
  final String title;
  final String? value;

  const _MetaTile({required this.title, this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style:
                const TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 3),
        Text(value ?? "—",
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _AddressRow extends StatelessWidget {
  final String label;
  final String? value;

  const _AddressRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text("$label: ",
            style: const TextStyle(fontWeight: FontWeight.w600)),
        Expanded(child: Text(value ?? "")),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  final String name;
  final int qty;
  final num price;
  final String imageUrl;
  final String Function(num) money;

  const _ItemRow({
    required this.name,
    required this.qty,
    required this.price,
    required this.imageUrl,
    required this.money,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              imageUrl,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) =>
                  Container(width: 50, height: 50, color: Colors.grey.shade200),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(name)),
          Text(
            money(price),
            style: const TextStyle(fontWeight: FontWeight.bold),
          )
        ],
      ),
    );
  }
}
