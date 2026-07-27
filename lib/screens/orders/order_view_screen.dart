// lib/screens/orders/order_view_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/add_review_sheet.dart';

class OrderViewScreen extends StatelessWidget {
  final String orderId;
  final Map<String, dynamic> data;

  const OrderViewScreen({
    super.key,
    required this.orderId,
    required this.data,
  });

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

  @override
  Widget build(BuildContext context) {
    final createdAt = data['createdAt'];
    final items = (data['items'] as List).cast<Map<String, dynamic>>();
    final total = (data['total'] ?? 0) as num;
    final status = data['status'] as String?;

    final address = data["address"] ?? {
      "name": "Unknown",
      "details": "-",
      "phone": "-",
    };

    final payment = data["payment"] ?? {"type": "cod"};

    final isPaid = payment["type"] == "card";
    final isCOD = payment["type"] == "cod";

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Invoice'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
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
                Row(
                  children: [
                  CircleAvatar(
  radius: 36, // BIGGER AVATAR
  backgroundColor: Colors.transparent,
  child: Image.asset(
    'assets/images/baby_moon_logo.png',
    width: 70,    // BIGGER IMAGE
    height: 70,
    fit: BoxFit.contain,
  ),
),



                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('BabyShopHub',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                        Text('Invoice',
                            style: TextStyle(fontSize: 13, color: Colors.black54)),
                      ],
                    ),
                    const Spacer(),
                    _InvoiceBadge(),
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(),

                Row(
                  children: [
                    Expanded(
                      child: _MetaTile(
                        title: 'Order ID',
                        value: '#${orderId.substring(0, 8).toUpperCase()}',
                      ),
                    ),
                    Expanded(
                      child: _MetaTile(
                        title: 'Date',
                        value: _fmtDate(createdAt),
                      ),
                    ),
                    Expanded(
                      child: _MetaTile(
                        title: 'Status',
                        valueWidget: _statusChip(status),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    const Text("Payment:",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 10),
                    if (isPaid) _paidChip(),
                    if (isCOD) _codChip(),
                  ],
                ),

                const SizedBox(height: 14),
                const Divider(),

                const Text(
                  "Delivery Address",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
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
    // NAME
    Text(
      address["name"] ?? "",
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 15,
      ),
    ),

    const SizedBox(height: 8),

    // Address
    Row(
      children: [
        const Text(
          "Address: ",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        Expanded(
          child: Text(address["details"] ?? ""),
        ),
      ],
    ),
    const SizedBox(height: 4),

    // City
    if (address["city"] != null && address["city"].toString().isNotEmpty)
      Row(
        children: [
          const Text(
            "City: ",
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          Expanded(child: Text(address["city"])),
        ],
      ),
    const SizedBox(height: 4),

    // Phone
    Row(
      children: [
        const Text(
          "Phone: ",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        Expanded(
          child: Text(address["phone"] ?? ""),
        ),
      ],
    ),
  ],
)

                ),

                const SizedBox(height: 14),
                const Divider(),

                _ItemsHeader(),
                const SizedBox(height: 4),
                ...items.map((m) => _ItemRow(
                      name: '${m['name']}',
                      qty: (m['qty'] ?? 0) as int,
                      price: (m['price'] ?? 0) as num,
                      imageUrl: '${m['imageUrl']}',
                      money: _money,
                      onReview: (status == 'Delivered')
                          ? _ReviewActionButton(
                              productId: m['id'],
                              userId: context.read<AuthProvider>().appUser?.uid ?? '',
                              userName: context.read<AuthProvider>().appUser?.name ?? '',
                            )
                          : null,
                    )),
                const Divider(),

                Align(
                  alignment: Alignment.centerRight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _kv('Subtotal', _money(total)),
                      _kv('Delivery', _money(0)),
                      const SizedBox(height: 6),

                      if (isPaid) ...[
                        _kv('Amount Paid', _money(total)),
                        _kv('Amount Due', _money(0)),
                      ],

                      if (isCOD) ...[
                        _kv('Amount Paid', _money(0)),
                        _kv('Amount Due', _money(total)),
                      ],

                    ],
                  ),
                ),

                const SizedBox(height: 16),
                const Divider(),

                Row(
                  children: [
                    QrImageView(
                      data: 'order:$orderId|total:$total',
                      size: 86,
                      backgroundColor: Colors.white,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Scan QR to verify order.\nThank you for shopping with BabyShopHub!',
                        style: TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                const Text(
                  '— This is a computer generated invoice —',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.black45),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$k: ',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: Colors.black54)),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _MetaTile extends StatelessWidget {
  final String title;
  final String? value;
  final Widget? valueWidget;

  const _MetaTile({required this.title, this.value, this.valueWidget});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 3),
        valueWidget ??
            Text(value ?? '—',
                style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _ItemsHeader extends StatelessWidget {
  const _ItemsHeader();

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: FontWeight.w700,
      color: Colors.blueGrey.shade700,
    );
    return Row(
      children: [
        const SizedBox(width: 54),
        Expanded(child: Text('Item', style: style)),
        SizedBox(width: 54, child: Text('Qty', style: style, textAlign: TextAlign.center)),
        SizedBox(width: 90, child: Text('Price', style: style, textAlign: TextAlign.right)),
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
  final Widget? onReview;

  const _ItemRow({
    required this.name,
    required this.qty,
    required this.price,
    required this.imageUrl,
    required this.money,
    this.onReview,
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
              width: 54,
              height: 54,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (onReview != null) onReview!,
              ],
            ),
          ),
          SizedBox(width: 54, child: Text('x$qty', textAlign: TextAlign.center)),
          SizedBox(
              width: 90, child: Text(money(price), textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}

class _InvoiceBadge extends StatelessWidget {
  const _InvoiceBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text('INVOICE', style: TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}

class _ReviewActionButton extends StatelessWidget {
  final String productId;
  final String userId;
  final String userName;

  const _ReviewActionButton({
    required this.productId,
    required this.userId,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .collection('reviews')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final exists = snapshot.data!.exists;

        if (exists) {
          return const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Icon(Icons.check_circle, size: 14, color: Colors.green),
                SizedBox(width: 4),
                Text(
                  "Reviewed",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: InkWell(
            onTap: () async {
              final result = await showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => AddReviewSheet(
                  productId: productId,
                  userId: userId,
                  userName: userName,
                  parentContext: context,
                ),
              );

              if (result == true && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Review submitted successfully!"),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            child: const Text(
              "Write Review",
              style: TextStyle(
                fontSize: 12,
                color: Colors.blue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      },
    );
  }
}
