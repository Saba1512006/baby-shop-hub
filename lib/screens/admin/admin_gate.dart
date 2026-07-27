import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'admin_dashboard.dart';

class AdminGate extends StatelessWidget {
  const AdminGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.appUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (auth.appUser!.isAdmin) {
      return const AdminDashboard();
    }

    return const Scaffold(
      body: Center(
        child: Text(
          "Access Denied (Admins Only)",
          style: TextStyle(fontSize: 18, color: Colors.red),
        ),
      ),
    );
  }
}
