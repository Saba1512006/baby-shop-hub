import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'admin_order_details_screen.dart';

/// Professional Admin Orders Management Screen
/// Features: Real-time order tracking, advanced filtering, statistics dashboard
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen>
    with SingleTickerProviderStateMixin {
  // ============================================
  // CONSTANTS & THEME
  // ============================================
  static const Color _primaryBlue = Color(0xFFDCEBFF);
  static const Color _primaryBlueDark = Color(0xFFDCEBFF);
  static const Color _backgroundColor = Color(0xFFF8F9FD);

  // ============================================
  // STATE VARIABLES
  // ============================================
  String _selectedStatus = 'Pending';
  String _dateFilter = 'All Time';
  DateTimeRange? _customDateRange;
  String _searchQuery = "";

  late AnimationController _animationController;
  final GlobalKey _searchBarKey = GlobalKey();
  late Stream<QuerySnapshot<Map<String, dynamic>>> _ordersStream;

  @override
  void initState() {
    super.initState();
    _ordersStream = FirebaseFirestore.instance.collection("orders").snapshots();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Helper: Date Range Text
  String get _dateFilterText {
    if (_dateFilter == 'Custom Range' && _customDateRange != null) {
      final start = DateFormat('MMM d').format(_customDateRange!.start);
      final end = DateFormat('MMM d').format(_customDateRange!.end);
      return '$start - $end';
    }
    return _dateFilter;
  }

  /// Process and filter orders based on current filters
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _processOrders(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    var filtered = docs.toList();

    // 1. Search
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      filtered = filtered.where((doc) {
        final data = doc.data();
        final id = doc.id.toLowerCase();
        final userId = (data["userId"] ?? "").toString().toLowerCase();
        final items = (data["items"] ?? []) as List;
        final hasProductMatch = items.any(
          (item) => (item["name"] ?? "").toString().toLowerCase().contains(q),
        );
        return id.contains(q) || userId.contains(q) || hasProductMatch;
      }).toList();
    }

    // 2. Status
    if (_selectedStatus != 'All') {
      filtered = filtered.where((doc) {
        final status = doc.data()["status"] ?? "Pending";
        return status == _selectedStatus;
      }).toList();
    }

    // 3. Date
    if (_dateFilter != 'All Time') {
      final now = DateTime.now();
      filtered = filtered.where((doc) {
        final raw = doc.data()["createdAt"];
        if (raw is! Timestamp) return false;
        final date = raw.toDate();

        switch (_dateFilter) {
          case 'Today':
            return date.year == now.year &&
                date.month == now.month &&
                date.day == now.day;
          case 'Last 7 Days':
            final startOf7DaysAgo = DateTime(
              now.year,
              now.month,
              now.day,
            ).subtract(const Duration(days: 7));
            return date.isAfter(startOf7DaysAgo);
          case 'Last 30 Days':
            final startOf30DaysAgo = DateTime(
              now.year,
              now.month,
              now.day,
            ).subtract(const Duration(days: 30));
            return date.isAfter(startOf30DaysAgo);
          case 'This Month':
            return date.year == now.year && date.month == now.month;
          case 'Custom Range':
            if (_customDateRange == null) return true;
            return date.isAfter(_customDateRange!.start) &&
                date.isBefore(
                  _customDateRange!.end.add(const Duration(days: 1)),
                );
          default:
            return true;
        }
      }).toList();
    }

    return filtered;
  }

  /// Calculate statistics from filtered orders
  Map<String, dynamic> _calculateStats(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    int pendingCount = 0;
    int shippedCount = 0;
    int deliveredCount = 0;
    int cancelledCount = 0;
    int todayOrders = 0;
    int thisMonthOrders = 0;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thisMonthStart = DateTime(now.year, now.month, 1);

    for (var doc in docs) {
      final data = doc.data();
      final status = data['status'] ?? 'Pending';

      if (status == 'Pending')
        pendingCount++;
      else if (status == 'Shipped')
        shippedCount++;
      else if (status == 'Delivered')
        deliveredCount++;
      else if (status == 'Cancelled')
        cancelledCount++;

      // Calculate date-based stats
      final raw = data['createdAt'];
      if (raw is Timestamp) {
        final date = raw.toDate();
        final dayDate = DateTime(date.year, date.month, date.day);

        // Today orders
        if (dayDate.isAtSameMomentAs(today)) {
          todayOrders++;
        }

        // This month orders
        if (date.isAfter(thisMonthStart) ||
            date.isAtSameMomentAs(thisMonthStart)) {
          thisMonthOrders++;
        }
      }
    }
    return {
      'todayOrders': todayOrders,
      'thisMonthOrders': thisMonthOrders,
      'pending': pendingCount,
      'shipped': shippedCount,
      'delivered': deliveredCount,
      'cancelled': cancelledCount,
    };
  }

  /// Compare documents for sorting
  int _compareDocs(
    QueryDocumentSnapshot<Map<String, dynamic>> a,
    QueryDocumentSnapshot<Map<String, dynamic>> b,
  ) {
    final dataA = a.data();
    final dataB = b.data();

    double price(Map<String, dynamic> d) => (d["total"] ?? 0).toDouble();
    DateTime date(Map<String, dynamic> d) {
      final r = d["createdAt"];
      return r is Timestamp ? r.toDate() : DateTime(0);
    }

    // Always sort Newest First
    return date(dataB).compareTo(date(dataA));
  }

  /// Group orders by date (Today, Yesterday, Older) with internal sorting
  Map<String, List<QueryDocumentSnapshot<Map<String, dynamic>>>> _groupOrders(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    List<QueryDocumentSnapshot<Map<String, dynamic>>> todayList = [];
    List<QueryDocumentSnapshot<Map<String, dynamic>>> yesterdayList = [];
    List<QueryDocumentSnapshot<Map<String, dynamic>>> olderList = [];

    for (var doc in docs) {
      final data = doc.data();
      final raw = data['createdAt'];
      if (raw == null || raw is! Timestamp) {
        olderList.add(doc);
        continue;
      }
      DateTime date = raw.toDate();
      final dayDate = DateTime(date.year, date.month, date.day);

      if (dayDate.isAtSameMomentAs(today)) {
        todayList.add(doc);
      } else if (dayDate.isAtSameMomentAs(yesterday)) {
        yesterdayList.add(doc);
      } else {
        olderList.add(doc);
      }
    }

    // Apply Sorting INSIDE groups
    todayList.sort(_compareDocs);
    yesterdayList.sort(_compareDocs);
    olderList.sort(_compareDocs);

    return {'Today': todayList, 'Yesterday': yesterdayList, 'Older': olderList};
  }

  /// Show date range picker dialog
  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _customDateRange,
    );
    if (picked != null) {
      setState(() {
        _customDateRange = picked;
        _dateFilter = 'Custom Range';
      });
    }
  }

  // ============================================
  // BUILD METHODS
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _ordersStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(_primaryBlue),
              ),
            );
          }

          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error.toString());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _buildEmptyState();
          }

          final allDocs = snapshot.data!.docs;
          final visibleDocs = _processOrders(allDocs);
          final stats = _calculateStats(
            allDocs,
          ); // Stats should reflect ALL orders, not just filtered ones
          final bool useGrouping = (_dateFilter == 'All Time');

          Map<String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>
          grouped = {};
          List<QueryDocumentSnapshot<Map<String, dynamic>>> flatList = [];

          if (useGrouping) {
            grouped = _groupOrders(visibleDocs);
          } else {
            flatList = visibleDocs;
            flatList.sort(_compareDocs);
          }

          return FadeTransition(
            opacity: _animationController,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildAppBar(stats),

                _buildSearchAndFilters(),

                _buildOrderList(visibleDocs, useGrouping, grouped, flatList),
              ],
            ),
          );
        },
      ),
    );
  }

  // WIDGET: Status Pill
  Widget _statusPill(String status, Color activeColor) {
    final isSelected = _selectedStatus == status;
    return GestureDetector(
      onTap: () => setState(() => _selectedStatus = status),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            if (!isSelected)
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Text(
          status,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey.shade700,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  // WIDGET: Stat Row
  Widget _buildStatRow(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // BUILDER: Group List
  Widget _buildListGroup(
    String title,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(
            title,
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
        ),
        ...docs.map(
          (doc) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: _buildOrderCard(doc, context),
          ),
        ),
      ],
    );
  }

  // WIDGET: Order Card
  Widget _buildOrderCard(QueryDocumentSnapshot doc, BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final total = (data['total'] ?? 0);
    final status = data['status'] ?? 'Pending';
    final items = (data['items'] ?? []) as List;

    // Status color
    Color sColor;
    Color sBg;
    switch (status) {
      case 'Pending':
        sColor = Colors.orange;
        sBg = Colors.orange.shade50;
        break;
      case 'Shipped':
        sColor = Colors.indigo;
        sBg = Colors.indigo.shade50;
        break;
      case 'Delivered':
        sColor = Colors.green;
        sBg = Colors.green.shade50;
        break;
      case 'Cancelled':
        sColor = Colors.red;
        sBg = Colors.red.shade50;
        break;
      default:
        sColor = Colors.grey;
        sBg = Colors.grey.shade50;
    }

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                AdminOrderDetailsScreen(orderId: doc.id, data: data),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          // Deep Shadow for "Pop"
          boxShadow: [
            BoxShadow(
              color: _primaryBlue.withOpacity(0.2), // Blue tinted shadow
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
          border: Border.all(color: Colors.grey.shade100),
        ),
        padding: const EdgeInsets.all(16),
        child: _buildOrderCardContent(
          data,
          doc.id,
          sColor,
          sBg,
          status,
          items,
          total,
        ),
      ),
    );
  }

  Widget _buildOrderCardContent(
    Map data,
    String id,
    Color sC,
    Color sB,
    String status,
    List items,
    var total,
  ) {
    final date = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final timeStr = DateFormat('h:mm a').format(date);

    final cancelledByRole = data["cancelledByRole"];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Order ID
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _primaryBlue.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    size: 16,
                    color: _primaryBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  "#${id.substring(0, 8).toUpperCase()}",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            // Status Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: sB,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status.toUpperCase(),
                style: TextStyle(
                  color: sC,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // User & Time
        Row(
          children: [
            const Icon(Icons.person, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Text(
              "${data['userId']}".isEmpty
                  ? "Unknown User"
                  : "${data['userId']}",
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
            const Spacer(),
            Text(
              timeStr,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
            ),
          ],
        ),

        // Cancellation
        if (status == "Cancelled")
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              cancelledByRole == "User"
                  ? "• Cancelled by Customer"
                  : cancelledByRole == "Seller"
                  ? "• Cancelled by You"
                  : "• Cancelled",
              style: TextStyle(
                color: Colors.red.shade400,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),

        const Divider(height: 24),

        // Items & Total
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                // Avatars
                for (var item in items.take(3))
                  Padding(
                    padding: const EdgeInsets.only(right: 4.0), // Spacing
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: Colors.white,
                      child: CircleAvatar(
                        radius: 12,
                        backgroundImage:
                            (item['imageUrl'] != null &&
                                item['imageUrl'].toString().isNotEmpty)
                            ? NetworkImage(item['imageUrl'])
                            : null,
                        backgroundColor: Colors.grey.shade200,
                      ),
                    ),
                  ),
                if (items.length > 3)
                  Padding(
                    padding: const EdgeInsets.only(left: 14.0),
                    child: Text(
                      "+${items.length - 3}",
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
              ],
            ),

            Text(
              "Rs ${NumberFormat('#,###').format(total)}",
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
          ],
        ),
      ],
    );
  }

  // ============================================
  // APP BAR & HEADER
  // ============================================

  // ============================================
  // APP BAR & HEADER
  // ============================================

  bool get _isMobile => MediaQuery.of(context).size.width < 800;

  Widget _buildAppBar(Map<String, dynamic> stats) {
    return SliverAppBar(
      expandedHeight: 380.0,
      floating: false,
      pinned: true,
      centerTitle: true,
      title: const Text(
        'Orders',
        style: TextStyle(
          color: Colors.black87,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      backgroundColor: _primaryBlue,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_primaryBlue, _primaryBlueDark],
            ),
          ),
          // Increased top padding for mobile to prevent overlap
          padding: EdgeInsets.fromLTRB(20, _isMobile ? 110 : 60, 20, 16),
          child: SingleChildScrollView(
            physics:
                const NeverScrollableScrollPhysics(), // Prevent inner scrolling issues
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Orders Management',
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 16),
                const SizedBox(height: 16),
                // Row 1
                Row(
                  children: [
                    Expanded(
                      child: _buildStatRow(
                        'Today', // Shortened label
                        '${stats['todayOrders']}',
                        Icons.today_rounded,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatRow(
                        'This Month', // Shortened label
                        '${stats['thisMonthOrders']}',
                        Icons.calendar_month_rounded,
                        Colors.purple,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Row 2
                Row(
                  children: [
                    Expanded(
                      child: _buildStatRow(
                        'Pending',
                        '${stats['pending']}',
                        Icons.pending_actions_rounded,
                        Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatRow(
                        'Shipped',
                        '${stats['shipped']}',
                        Icons.local_shipping_rounded,
                        Colors.indigo,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Row 3
                Row(
                  children: [
                    Expanded(
                      child: _buildStatRow(
                        'Delivered',
                        '${stats['delivered']}',
                        Icons.check_circle_rounded,
                        Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatRow(
                        'Cancelled',
                        '${stats['cancelled']}',
                        Icons.cancel_rounded,
                        Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================
  // SEARCH & FILTERS
  // ============================================

  Widget _buildSearchAndFilters() {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: _OrderSearchBar(
              key: _searchBarKey,
              onChanged: (v) {
                setState(() {
                  _searchQuery = v.trim();
                });
              },
            ),
          ),

          // Status Filter Pills
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _statusPill('All', Colors.blue),
                  _statusPill('Pending', Colors.orange),
                  _statusPill('Shipped', Colors.indigo),
                  _statusPill('Delivered', Colors.green),
                  _statusPill('Cancelled', Colors.red),
                ],
              ),
            ),
          ),

          // Date Filter (Full Width)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: _buildFilterChip(
              label: _dateFilterText,
              icon: Icons.calendar_today_rounded,
              onTap: () => _showDateFilterDialog(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: _primaryBlue),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down_rounded,
              size: 20,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDateFilterDialog() async {
    await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 20),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Filter by Date',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 20),
              ...[
                'All Time',
                'Today',
                'Last 7 Days',
                'Last 30 Days',
                'This Month',
                'Custom Range',
              ].map(
                (option) => ListTile(
                  title: Text(option),
                  trailing: _dateFilter == option
                      ? Icon(Icons.check_rounded, color: _primaryBlue)
                      : null,
                  onTap: () {
                    Navigator.pop(context, option);
                    if (option == 'Custom Range') {
                      _pickDateRange();
                    } else {
                      setState(() {
                        _dateFilter = option;
                        if (option != 'Custom Range') {
                          _customDateRange = null;
                        }
                      });
                    }
                  },
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================
  // ORDER LIST
  // ============================================

  Widget _buildOrderList(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> visibleDocs,
    bool useGrouping,
    Map<String, List<QueryDocumentSnapshot<Map<String, dynamic>>>> grouped,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> flatList,
  ) {
    if (visibleDocs.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.inbox_rounded, size: 80, color: Colors.grey.shade300),
              const SizedBox(height: 16),
              Text(
                'No orders found',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Try adjusting your filters',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
              ),
            ],
          ),
        ),
      );
    }

    if (useGrouping) {
      return SliverList(
        delegate: SliverChildListDelegate([
          if (grouped['Today'] != null && grouped['Today']!.isNotEmpty)
            _buildListGroup('Today', grouped['Today']!),
          if (grouped['Yesterday'] != null && grouped['Yesterday']!.isNotEmpty)
            _buildListGroup('Yesterday', grouped['Yesterday']!),
          if (grouped['Older'] != null && grouped['Older']!.isNotEmpty)
            _buildListGroup('Older', grouped['Older']!),
          const SizedBox(height: 20),
        ]),
      );
    } else {
      return SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: _buildOrderCard(flatList[index], context),
          ),
          childCount: flatList.length,
        ),
      );
    }
  }

  // ============================================
  // ERROR & EMPTY STATES
  // ============================================

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 60,
                color: Colors.red.shade400,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Something went wrong',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => setState(() {}),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _primaryBlue.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.shopping_bag_outlined,
                size: 60,
                color: _primaryBlue,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No orders yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Orders will appear here once customers start placing them',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderSearchBar extends StatefulWidget {
  final ValueChanged<String> onChanged;
  const _OrderSearchBar({super.key, required this.onChanged});

  @override
  State<_OrderSearchBar> createState() => _OrderSearchBarState();
}

class _OrderSearchBarState extends State<_OrderSearchBar> {
  final TextEditingController _ctrl = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _ctrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _ctrl,
        decoration: InputDecoration(
          hintText: 'Search by order ID, user, or product...',
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: Icon(Icons.search_rounded, color: Colors.grey.shade400),
          suffixIcon: (_ctrl.text.isNotEmpty)
              ? IconButton(
                  icon: Icon(Icons.clear_rounded, color: Colors.grey.shade400),
                  onPressed: () {
                    _ctrl.clear();
                    _debounce?.cancel();
                    widget.onChanged("");
                    setState(() {}); 
                  },
                )
              : null,

          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
        ),
        onChanged: (v) {
          setState(() {}); // update clear icon
          if (_debounce?.isActive ?? false) _debounce!.cancel();
          _debounce = Timer(const Duration(milliseconds: 500), () {
             widget.onChanged(v);
          });
        },
      ),
    );
  }
}
