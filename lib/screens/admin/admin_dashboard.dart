// lib/screens/admin/admin_dashboard.dart

import 'package:baby_shop_hub/screens/admin/admin_collections.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../home_screen.dart';

import 'admin_profile_screen.dart';
import 'admin_products_screen.dart';
import 'admin_brands_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_users_screen.dart';
import '../support/admin_support_screen.dart';
import '../feedback/admin_feedback_view.dart';

import 'admin_reports_screen.dart' as reports;
import 'admin_category_manager.dart' as cat;
import 'admin_banners.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),

      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: Container(
          padding: const EdgeInsets.only(
            top: 30,
            left: 16,
            right: 16,
            bottom: 10,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black87),
                onPressed: () => Navigator.pop(context),
              ),
              const Expanded(
                child: Text(
                  "Admin Dashboard",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.storefront_outlined,
                  color: Colors.black87,
                ),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const HomeScreen()),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.redAccent),
                onPressed: () async {
                  await auth.logout();
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/home',
                      (route) => false,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User Profile & Mode Indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AdminProfileScreen(),
                    ),
                  );
                },
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.blue.shade50,
                      backgroundImage:
                          (auth.appUser?.imageUrl != null &&
                              auth.appUser!.imageUrl!.isNotEmpty)
                          ? NetworkImage(auth.appUser!.imageUrl!)
                          : null,
                      child:
                          (auth.appUser?.imageUrl == null ||
                              auth.appUser!.imageUrl!.isEmpty)
                          ? const Icon(Icons.person, color: Colors.blue)
                          : null,
                    ),

                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auth.appUser?.name ?? "Admin",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const Text(
                          "Administrator",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.blue.withOpacity(0.2)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.verified_user, size: 14, color: Colors.blue),
                    SizedBox(width: 6),
                    Text(
                      "Admin Mode",
                      style: TextStyle(
                        color: Colors.blue,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            "Overview",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 18),
          _realtimeStats(),

          const SizedBox(height: 30),
          const Text(
            "Monthly Orders",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          _monthlyOrdersChart(),

          const SizedBox(height: 28),
          const Text(
            "Management",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 14),

          _menuTile("Manage Orders", Icons.receipt_long, Colors.orange, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminOrdersScreen()),
            );
          }),

          _menuTile("Manage Products", Icons.inventory, Colors.indigo, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminProductsScreen()),
            );
          }),

          _menuTile(
            "Manage Collections",
            Icons.collections,
            Colors.pinkAccent,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminCollections()),
              );
            },
          ),

          _menuTile("Manage Banners", Icons.view_carousel, Colors.cyan, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminBanners()),
            );
          }),

          _menuTile("Manage Categories", Icons.category, Colors.deepPurple, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => cat.AdminCategoryManager()),
            );
          }),

          _menuTile(
            "Manage Brands",
            Icons.store_mall_directory,
            Colors.teal,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminBrandsScreen()),
              );
            },
          ),

          _menuTile("Manage Users", Icons.people, Colors.green, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminUsersScreen()),
            );
          }),

          _menuTile("Reports & Insights", Icons.analytics, Colors.blue, () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const reports.AdminReportsScreen(),
              ),
            );
          }),

          _menuTile(
            "Support Tickets",
            Icons.support_agent,
            Colors.redAccent,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminSupportScreen()),
              );
            },
          ),

          _menuTile("App Ratings", Icons.star, Colors.amber, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminFeedbackView()),
            );
          }),
        ],
      ),
    );
  }

  Widget _realtimeStats() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildDashboardCard(
                "Products",
                Icons.inventory_2_rounded,
                Colors.blue,
                FirebaseFirestore.instance.collection("products").snapshots(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDashboardCard(
                "Users",
                Icons.people_alt_rounded,
                Colors.green,
                FirebaseFirestore.instance.collection("users").snapshots(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildDashboardCard(
          "This Month's Orders",
          Icons.shopping_bag_rounded,
          Colors.orange,
          FirebaseFirestore.instance.collection("orders").snapshots(),
          isOrdersConfig: true,
        ),
      ],
    );
  }

  Widget _buildDashboardCard(
    String title,
    IconData icon,
    Color color,
    Stream<QuerySnapshot> stream, {
    bool isOrdersConfig = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFDCEBFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: StreamBuilder<QuerySnapshot>(
        stream: stream,
        builder: (_, snap) {
          int count = 0;
          if (snap.hasData) {
            if (isOrdersConfig) {
              final now = DateTime.now();
              final startOfMonth = DateTime(now.year, now.month, 1);
              count = snap.data!.docs.where((d) {
                final data = d.data() as Map<String, dynamic>;
                final ts = data['createdAt'];
                if (ts is Timestamp) {
                  return ts.toDate().isAfter(startOfMonth) ||
                      ts.toDate().isAtSameMomentAs(startOfMonth);
                }
                return false;
              }).length;
            } else {
              count = snap.data!.docs.length;
            }
          }

          return Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "$count",
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _monthlyOrdersChart() {
    final year = DateTime.now().year;

    return Container(
      decoration: cardDecoration(),
      padding: const EdgeInsets.all(16),
      height: 280,
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection("orders").snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          Map<int, int> monthly = {};
          for (var d in snap.data!.docs) {
            final data = d.data() as Map<String, dynamic>;
            final ts = data['createdAt'];
            if (ts is Timestamp) {
              final date = ts.toDate();
              if (date.year == year) {
                monthly[date.month] = (monthly[date.month] ?? 0) + 1;
              }
            }
          }

          final spots = List.generate(
            12,
            (i) => FlSpot((i + 1).toDouble(), (monthly[i + 1] ?? 0).toDouble()),
          );

          return LineChart(
            LineChartData(
              minX: 1,
              maxX: 12,
              minY: 0,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (value) =>
                    FlLine(color: Colors.grey.withOpacity(.2), strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),

              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    interval: 1,
                    getTitlesWidget: (value, _) => Text(
                      _month(value.toInt()),
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    getTitlesWidget: (value, _) => Text(
                      value.toInt().toString(),
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),

              lineBarsData: [
                LineChartBarData(
                  isCurved: true,
                  spots: spots,
                  color: Colors.blue,
                  barWidth: 4,
                  belowBarData: BarAreaData(
                    show: true,
                    color: Colors.blue.withOpacity(.18),
                  ),
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (p, v, bar, i) => FlDotCirclePainter(
                      radius: 4,
                      color: Colors.blue,
                      strokeWidth: 2,
                      strokeColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _month(int m) {
    const list = [
      "",
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];
    if (m < 1 || m > 12) return "";
    return list[m];
  }

  Widget _menuTile(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: Colors.black87,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: Colors.grey.shade400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  BoxDecoration cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 20,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}
