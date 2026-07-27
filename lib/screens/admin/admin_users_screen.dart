import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

void _showFullImage(BuildContext context, String imageUrl) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (_) {
      return Stack(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              color: Colors.black.withOpacity(0.9),
              alignment: Alignment.center,
              child: InteractiveViewer(
                child: Image.network(imageUrl, fit: BoxFit.contain),
              ),
            ),
          ),

          Positioned(
            top: 40,
            right: 20,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 32),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      );
    },
  );
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String search = "";
  final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";

  @override
  Widget build(BuildContext context) {
    final users = FirebaseFirestore.instance
        .collection('users')
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Manage Users',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),

      body: Column(
        children: [
          // SEARCH BAR
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => search = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search name or email",
                filled: true,
                fillColor: Colors.grey.shade100,
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: users.snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snap.hasData || snap.data!.docs.isEmpty) {
                  return const Center(child: Text('No users found.'));
                }

                final docs = snap.data!.docs.where((d) {
                  final data = d.data();
                  final name = (data['name'] ?? '').toLowerCase();
                  final email = (data['email'] ?? '').toLowerCase();
                  return name.contains(search) || email.contains(search);
                }).toList();

                if (docs.isEmpty) {
                  return const Center(child: Text("No matching users found"));
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 20),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final doc = docs[i];
                    final data = doc.data();

                    final isSelf = doc.id == currentUserId;
                    final isAdmin = data['isAdmin'] ?? false;
                    final isActive = data['isActive'] ?? true;
                    final lastActive = data['lastActive'] != null
                        ? (data['lastActive'] as Timestamp).toDate()
                        : null;

                    final createdAt = data["createdAt"] != null
                        ? (data["createdAt"] as Timestamp).toDate()
                        : null;

                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                UserDetailPage(id: doc.id, data: data),
                          ),
                        );
                      },

                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),

                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                if (data["imageUrl"] != null &&
                                    data["imageUrl"].toString().isNotEmpty) {
                                  _showFullImage(context, data["imageUrl"]);
                                }
                              },
                              child: CircleAvatar(
                                radius: 26,
                                backgroundColor: Colors.blue.shade50,
                                backgroundImage:
                                    (data["imageUrl"] != null &&
                                        data["imageUrl"].toString().isNotEmpty)
                                    ? NetworkImage(data["imageUrl"])
                                    : null,
                                child:
                                    (data["imageUrl"] == null ||
                                        data["imageUrl"].toString().isEmpty)
                                    ? const Icon(
                                        Icons.person,
                                        color: Colors.blue,
                                      )
                                    : null,
                              ),
                            ),

                            const SizedBox(width: 16),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Wrap(
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              data['name'] ?? "No Name",
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            if (isSelf)
                                              Container(
                                                margin: const EdgeInsets.only(
                                                  left: 8,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.green.shade100,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  "active",
                                                  style: TextStyle(
                                                    color:
                                                        Colors.green.shade800,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),

                                      if (isAdmin)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.amber,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: const Text(
                                            "ADMIN",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),

                                  const SizedBox(height: 4),

                                  Text(
                                    data['email'] ?? '',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.black54,
                                    ),
                                  ),

                                  if (lastActive != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        "Last Active: ${lastActive.toString().substring(0, 16)}",
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),

                                  if (createdAt != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        "Joined: ${createdAt.toString().substring(0, 16)}",
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 10),

                            if (!isSelf)
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? Colors.green
                                      : Colors.redAccent,
                                  shape: BoxShape.circle,
                                ),
                              ),

                            if (!isSelf)
                              PopupMenuButton<String>(
                                onSelected: (v) async {
                                  if (v == "toggleAdmin") {
                                    await doc.reference.update({
                                      "isAdmin": !isAdmin,
                                    });
                                  }

                                  if (v == "toggleActive") {
                                    await doc.reference.update({
                                      "isActive": !isActive,
                                    });
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: "toggleAdmin",
                                    child: Text(
                                      isAdmin ? "Remove Admin" : "Make Admin",
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: "toggleActive",
                                    child: Text(
                                      isActive
                                          ? "Deactivate User"
                                          : "Activate User",
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// USER DETAIL PAGE --------------------------------------------------

class UserDetailPage extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;

  const UserDetailPage({super.key, required this.id, required this.data});

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? "";
    final isSelf = currentUid == id;

    final list = data["addressList"] ?? [];
    Map? preferred;

    if (list.isNotEmpty) {
      preferred = list.firstWhere(
        (e) => e["title"] == "Home",
        orElse: () => null,
      );
      preferred ??= list.firstWhere(
        (e) => e["title"] == "Work",
        orElse: () => null,
      );
      preferred ??= list.firstWhere(
        (e) => e["title"] == "Other",
        orElse: () => null,
      );
    }

    final isActive = data["isActive"] ?? true;
    final isAdmin = data["isAdmin"] ?? false;

    final createdAt = data["createdAt"] != null
        ? (data["createdAt"] as Timestamp).toDate()
        : null;

    final phone = isSelf && isAdmin
        ? ""
        : (data["phone"]?.toString().isNotEmpty == true
              ? data["phone"]
              : preferred?["phone"] ?? "");

    final city = isSelf && isAdmin
        ? ""
        : (data["city"]?.toString().isNotEmpty == true
              ? data["city"]
              : preferred?["city"] ?? "");

    final addressDetails = isSelf && isAdmin ? "" : preferred?["details"] ?? "";

    return Scaffold(
      appBar: AppBar(title: Text(data["name"] ?? "User")),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 10),

          Center(
            child: GestureDetector(
              onTap: () {
                if (data["imageUrl"] != null &&
                    data["imageUrl"].toString().isNotEmpty) {
                  _showFullImage(context, data["imageUrl"]);
                }
              },
              child: CircleAvatar(
                radius: 45,
                backgroundColor: Colors.blue.shade100,
                backgroundImage:
                    (data["imageUrl"] != null &&
                        data["imageUrl"].toString().isNotEmpty)
                    ? NetworkImage(data["imageUrl"])
                    : null,
                child:
                    (data["imageUrl"] == null ||
                        data["imageUrl"].toString().isEmpty)
                    ? const Icon(Icons.person, size: 50, color: Colors.blue)
                    : null,
              ),
            ),
          ),

          const SizedBox(height: 20),

          detailTile("Name", data["name"]),
          detailTile("Email", data["email"]),

          // Status (always visible)
          detailTile("Status", isActive ? "Active" : "Inactive"),

          // Role (always visible)
          detailTile("Role", isAdmin ? "Admin" : "User"),

          // Phone, City, Address → only for normal users
          if (!isAdmin) detailTile("Phone", phone.isEmpty ? "N/A" : phone),

          if (!isAdmin) detailTile("City", city.isEmpty ? "N/A" : city),

          if (!isAdmin)
            detailTile(
              "Address",
              addressDetails.isEmpty ? "N/A" : addressDetails,
            ),

          // Joined date (always visible)
          if (createdAt != null) detailTile("Joined", createdAt.toString()),

          const SizedBox(height: 20),

          // DEACTIVATE BUTTON
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isSelf
                  ? Colors.grey
                  : (isActive ? Colors.red : Colors.green),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: isSelf
                ? null
                : () async {
                    await FirebaseFirestore.instance
                        .collection("users")
                        .doc(id)
                        .update({"isActive": !isActive});
                    Navigator.pop(context);
                  },
            child: Text(
              isSelf
                  ? "Current Login"
                  : (isActive ? "Deactivate User" : "Activate User"),
            ),
          ),

          const SizedBox(height: 10),

          // ADMIN BUTTON
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isSelf
                  ? Colors.grey
                  : (isAdmin ? Colors.orange : Colors.blue),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: isSelf
                ? null
                : () async {
                    await FirebaseFirestore.instance
                        .collection("users")
                        .doc(id)
                        .update({"isAdmin": !isAdmin});
                    Navigator.pop(context);
                  },
            child: Text(
              isSelf
                  ? "Admin Account"
                  : (isAdmin ? "Remove Admin" : "Make Admin"),
            ),
          ),
        ],
      ),
    );
  }

  Widget detailTile(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$label: ",
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? "N/A" : value,
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
