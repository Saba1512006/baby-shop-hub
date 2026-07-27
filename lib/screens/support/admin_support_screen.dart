import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AdminSupportScreen extends StatefulWidget {
  const AdminSupportScreen({super.key});

  @override
  State<AdminSupportScreen> createState() => _AdminSupportScreenState();
}

class _AdminSupportScreenState extends State<AdminSupportScreen> {
  String _filterStatus = 'Open';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text("Support Tickets"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (v) => setState(() => _filterStatus = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: "All", child: Text("All Tickets")),
              PopupMenuItem(value: "Open", child: Text("Open")),
              PopupMenuItem(value: "Resolved", child: Text("Resolved")),
              PopupMenuItem(value: "Closed", child: Text("Closed")),
            ],
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  "Error: ${snapshot.error}",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          var docs = List<DocumentSnapshot>.from(snapshot.data?.docs ?? []);
          docs.sort((a, b) {
            final dataA = a.data() as Map<String, dynamic>;
            final dataB = b.data() as Map<String, dynamic>;
            final t1 = dataA['createdAt'] as Timestamp?;
            final t2 = dataB['createdAt'] as Timestamp?;
            if (t1 == null && t2 == null) return 0;
            if (t1 == null) return 1;
            if (t2 == null) return -1;
            return t2.compareTo(t1); // Descending
          });
          if (docs.isEmpty) {
            return const Center(child: Text("No tickets found"));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final doc = docs[i];
              final data = doc.data() as Map<String, dynamic>;
              return _TicketCard(docId: doc.id, data: data);
            },
          );
        },
      ),
    );
  }

  Stream<QuerySnapshot> _getStream() {
    Query q = FirebaseFirestore.instance.collection('support_tickets');

    if (_filterStatus != 'All') {
      q = q.where('status', isEqualTo: _filterStatus);
    }
    return q.snapshots();
  }
}

class _TicketCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;

  const _TicketCard({required this.docId, required this.data});

  @override
  Widget build(BuildContext context) {
    final status = data['status'] ?? 'Open';
    final subject = data['subject'] ?? 'No Subject';
    final message = data['message'] ?? '';
    final userName = data['userName'] ?? 'Unknown User';
    final date = (data['createdAt'] as Timestamp?)?.toDate();

    final last = (data['lastUpdate'] as Timestamp?)?.toDate();
    final now = DateTime.now();

    if (status == "Open" && date != null) {
      if (now.difference(date).inDays >= 5) {
        FirebaseFirestore.instance
            .collection('support_tickets')
            .doc(docId)
            .update({"status": "Closed"});
      }
    }

    if (status == "Resolved" && last != null) {
      if (now.difference(last).inDays >= 1) {
        FirebaseFirestore.instance
            .collection('support_tickets')
            .doc(docId)
            .update({"status": "Closed"});
      }
    }

    Color statusColor = Colors.orange;
    if (status == 'Resolved') statusColor = Colors.green;
    if (status == 'Closed') statusColor = Colors.grey;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            final parentContext = context; // store stable context
            _showReplyDialog(parentContext);
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        status.toUpperCase(),
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (date != null)
                      Text(
                        DateFormat('MMM d, HH:mm').format(date),
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  subject,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "From: $userName",
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black87),
                ),
                if (data['adminReply'] != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 14,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          "Replied",
                          style: TextStyle(fontSize: 12, color: Colors.green),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showReplyDialog(BuildContext parentContext) {
    final replyController = TextEditingController(text: data['adminReply']);
    String selectedStatus = data['status'] ?? 'Open';

    final bool isClosed = selectedStatus == "Closed";

    showDialog(
      context: parentContext,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text("Manage Ticket"),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Status",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),

                  // STATUS DROPDOWN WITH ONE-WAY FLOW
                  DropdownButtonFormField<String>(
                    value: selectedStatus,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: "Open",
                        enabled:
                            selectedStatus ==
                            "Open", // disable once moved ahead
                        child: Text(
                          "Open",
                          style: TextStyle(
                            color: selectedStatus == "Open"
                                ? Colors.black
                                : Colors.grey,
                          ),
                        ),
                      ),
                      const DropdownMenuItem(
                        value: "Resolved",
                        child: Text("Resolved"),
                      ),
                      const DropdownMenuItem(
                        value: "Closed",
                        child: Text("Closed"),
                      ),
                    ],
                    onChanged: isClosed
                        ? null
                        : (v) {
                            if (selectedStatus == "Resolved" && v == "Open")
                              return;
                            setState(() => selectedStatus = v!);
                          },
                  ),

                  const SizedBox(height: 16),
                  const Text(
                    "Reply",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),

                  // DISABLE REPLY WHEN CLOSED
                  TextField(
                    controller: replyController,
                    maxLines: 5,
                    enabled: !isClosed,
                    decoration: const InputDecoration(
                      hintText: "Type your response here...",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),

            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xffdbeafe),
                  foregroundColor: Colors.black87,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: Colors.black.withOpacity(0.15), // soft border
                      width: 1,
                    ),
                  ),
                ),
                onPressed: isClosed
                    ? null
                    : () async {
                        final reply = replyController.text.trim();

                        // VALIDATION ------------------------
                        if (reply.isNotEmpty) {
                          final onlyNumbers = RegExp(r'^\d+$');
                          if (onlyNumbers.hasMatch(reply)) {
                            ScaffoldMessenger.of(parentContext).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "Reply cannot contain numbers only.",
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }

                          if (reply.length < 5) {
                            ScaffoldMessenger.of(parentContext).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "Reply must be at least 5 characters.",
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }

                          if (reply.length > 300) {
                            ScaffoldMessenger.of(parentContext).showSnackBar(
                              SnackBar(
                                content: Text(
                                  "Reply cannot exceed 300 characters. (${reply.length}/300)",
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                        }
                        // ------------------------------------

                        final previousStatus = data['status'];
                        final previousReply = data['adminReply'] ?? "";

                        final noChanges =
                            previousStatus == selectedStatus &&
                            previousReply == reply;

                        Navigator.pop(parentContext);

                        if (noChanges) {
                          ScaffoldMessenger.of(parentContext)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              const SnackBar(
                                content: Text("No changes to update"),
                                backgroundColor: Colors.orange,
                                duration: Duration(seconds: 2),
                              ),
                            );
                          return;
                        }

                        ScaffoldMessenger.of(parentContext)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text("Updating ticket..."),
                              backgroundColor: Colors.blue,
                              duration: Duration(seconds: 1),
                            ),
                          );

                        await FirebaseFirestore.instance
                            .collection('support_tickets')
                            .doc(docId)
                            .update({
                              'status': selectedStatus,
                              'adminReply': reply.isEmpty ? null : reply,
                              'lastUpdate': FieldValue.serverTimestamp(),
                            });

                        await Future.delayed(Duration(seconds: 1));

                        ScaffoldMessenger.of(parentContext)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text("Ticket updated successfully!"),
                              backgroundColor: Colors.green,
                              duration: Duration(seconds: 2),
                            ),
                          );
                      },
                child: const Text(
                  "Update Ticket",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
