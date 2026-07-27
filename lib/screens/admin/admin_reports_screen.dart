// lib/screens/admin/admin_reports_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  Map<String, int> monthlyOrders = {};
  Map<String, int> productSales = {};
  Map<String, int> categorySales = {};
  Map<String, String> categoryMap = {}; // categoryId -> categoryName
  bool loading = true;
  String errorMsg = '';

  @override
  void initState() {
    super.initState();
    loadStats();
  }

  Future<void> loadStats() async {
    setState(() {
      loading = true;
      errorMsg = '';
    });

    try {
      final ordersSnap =
          await FirebaseFirestore.instance.collection('orders').get();
      final productsSnap =
          await FirebaseFirestore.instance.collection('products').get();
      final categoriesSnap =
          await FirebaseFirestore.instance.collection('categories').get();

      // Build categoryId -> name map (safe - fallback used)
      final Map<String, String> cMap = {};
      for (var c in categoriesSnap.docs) {
        final data = c.data();
        final name = (data['name'] != null) ? data['name'].toString() : 'Unknown';
        cMap[c.id] = name;
      }

      Map<String, int> monthly = {};
      Map<String, int> prodCount = {};
      Map<String, int> catCount = {};

      for (var doc in ordersSnap.docs) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        final ts = data['createdAt'];

        // Monthly orders (use server timestamp field if present)
        if (ts != null && ts is Timestamp) {
          final d = ts.toDate();
          final key = "${d.month}-${d.year}";
          monthly[key] = (monthly[key] ?? 0) + 1;
        }

        // Product-wise sales (items[] in order)
        final itemsRaw = data['items'];
        if (itemsRaw is List) {
          for (var itemRaw in itemsRaw) {
            if (itemRaw is Map) {
              final name = (itemRaw['name'] ?? 'Unknown').toString();

              final rawQty = itemRaw['qty'] ?? 1;

              // safe conversion to int
              final int qty = (rawQty is int)
                  ? rawQty
                  : (rawQty is double)
                      ? rawQty.toInt()
                      : int.tryParse(rawQty.toString()) ?? 1;

              prodCount[name] = (prodCount[name] ?? 0) + qty;
            }
          }
        }
      }

      // Category counts from products collection (categoryId field)
      for (var prod in productsSnap.docs) {
        final data = prod.data() as Map<String, dynamic>? ?? {};
        final categoryId = data['categoryId'];
        final categoryName = (categoryId != null) ? (cMap[categoryId] ?? 'Other') : (data['category'] ?? 'Other');

        final key = categoryName.toString();
        catCount[key] = (catCount[key] ?? 0) + 1;
      }

      setState(() {
        categoryMap = cMap;
        monthlyOrders = monthly;
        productSales = prodCount;
        categorySales = catCount;
        loading = false;
      });
    } catch (e, st) {
      setState(() {
        loading = false;
        errorMsg = "Error loading reports: $e";
      });
      debugPrint("Error loading reports: $e\n$st");
    }
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF3A86FF);
    final year = DateTime.now().year;

    final topProducts = (productSales.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)))
        .take(5)
        .toList();

    final categoryData = categorySales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text("Reports & Analytics"),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: loadStats,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : errorMsg.isNotEmpty
                ? SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height - 120,
                      child: Center(child: Text(errorMsg)),
                    ),
                  )
                : SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Monthly Orders chart
                        _card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Monthly Orders ($year)",
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 260,
                                child: _buildMonthlyLineChart(primary, year),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Top products
                        Text("Top Selling Products", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        _card(
                          child: Column(
                            children: topProducts.isEmpty
                                ? [
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 32),
                                      child: Center(child: Text("No sales data yet")),
                                    )
                                  ]
                                : topProducts.map((e) {
                                    return ListTile(
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                                      leading: CircleAvatar(
                                        backgroundColor: Colors.amber.shade100,
                                        child: const Icon(Icons.local_offer, color: Colors.amber),
                                      ),
                                      title: Text(e.key),
                                      trailing: Text("${e.value} sold", style: const TextStyle(fontWeight: FontWeight.w600)),
                                    );
                                  }).toList(),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Category distribution (pie)
                        Text("Category Distribution", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        _card(
                          child: SizedBox(
                            height: 260,
                            child: categoryData.isEmpty
                                ? const Center(child: Text("No category data"))
                                : _buildCategoryPie(categoryData, primary),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Optional: raw tables or list view for deeper inspection
                        Text("All categories", style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        _card(
                          child: Column(
                            children: categoryData.map((e) {
                              return ListTile(
                                title: Text(e.key),
                                trailing: Text(e.value.toString()),
                              );
                            }).toList(),
                          ),
                        ),

                        const SizedBox(height: 30),
                        Center(child: Text("", style: TextStyle(color: Colors.black54))),
                      ],
                    ),
                  ),
      ),
    );
  }

  // -----------------------------
  // Monthly line chart (uses monthlyOrders map built as "month-year" => count)
  // -----------------------------
  Widget _buildMonthlyLineChart(Color primary, int year) {
    // Build array of counts for months 1..12
    final List<double> counts = List.generate(12, (i) => (monthlyOrders["${i + 1}-$year"] ?? 0).toDouble());

    final spots = List.generate(12, (i) => FlSpot((i + 1).toDouble(), counts[i]));

    final maxY = (counts.isEmpty ? 1 : (counts.reduce((a, b) => a > b ? a : b))).clamp(1, double.infinity);

    return LineChart(
      LineChartData(
        minX: 1,
        maxX: 12,
        minY: 0,
        maxY: (maxY * 1.4).ceilToDouble(),
        gridData: FlGridData(
          show: true,
          horizontalInterval: (maxY / 4).clamp(1, double.infinity),
          getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.withOpacity(.12), strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36, interval: (maxY / 4).clamp(1, double.infinity), getTitlesWidget: (val, meta) {
            return Padding(
              padding: const EdgeInsets.only(right: 6.0),
              child: Text(val.toInt().toString(), style: const TextStyle(fontSize: 10, color: Colors.black54)),
            );
          })),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final label = _month(value.toInt());
                return Padding(
                  padding: const EdgeInsets.only(top: 6.0),
                  child: Text(label, style: const TextStyle(fontSize: 10, color: Colors.black87)),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: primary,
            barWidth: 3.5,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                radius: 4,
                color: primary,
                strokeWidth: 2,
                strokeColor: Colors.white,
              ),
            ),
            belowBarData: BarAreaData(show: true, color: primary.withOpacity(.16)),
          ),
        ],
        extraLinesData: ExtraLinesData(),
      ),
    );
  }

  // -----------------------------
  // Category pie chart builder
  // -----------------------------
  Widget _buildCategoryPie(List<MapEntry<String, int>> data, Color primary) {
    final total = data.fold<int>(0, (sum, e) => sum + e.value);
    // limit sections to top 6 (rest combined as "Other")
    final top = data.take(6).toList();
    final others = data.length > 6 ? data.sublist(6) : [];
int othersValue = others.fold<int>(0, (s, e) => s + (e.value as int));

    final sections = <PieChartSectionData>[];
    for (var e in top) {
      final pct = total == 0 ? 0.0 : (e.value / total) * 100;
      final color = Colors.primaries[e.key.hashCode % Colors.primaries.length];
      sections.add(PieChartSectionData(
        value: e.value.toDouble(),
        color: color,
        radius: 72,
        title: "${e.key}\n${e.value} (${pct.toStringAsFixed(0)}%)",
        titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      ));
    }

    if (othersValue > 0) {
      final pct = (othersValue / total) * 100;
      sections.add(PieChartSectionData(
        value: othersValue.toDouble(),
        color: Colors.grey,
        radius: 72,
        title: "Other\n$othersValue (${pct.toStringAsFixed(0)}%)",
        titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      ));
    }

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 36,
        sectionsSpace: 6,
      ),
    );
  }

  // small reusable white card
  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))],
      ),
      padding: const EdgeInsets.all(14),
      child: child,
    );
  }

  String _month(int m) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    if (m < 1 || m > 12) return '';
    return months[m];
  }
}
