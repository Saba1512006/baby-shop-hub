// lib/helpers/require_login.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../screens/login_screen.dart';

Future<bool> requireLogin(BuildContext context) async {
  final auth = context.read<AuthProvider>();

  // Already logged in?
  if (auth.firebaseUser != null) {
    if (auth.appUser != null && auth.appUser!.isActive) {
      return true;
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Your account is deactivated.")),
      );
      return false;
    }
  }

  // Ask user to login
  final choice = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text("Login Required"),
      content: const Text("Please login to continue."),
      actions: [
        TextButton(
          child: const Text("Cancel"),
          onPressed: () => Navigator.pop(context, false),
        ),
        FilledButton(
          child: const Text("Login Now"),
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );

  if (choice != true) return false;

  // Redirect to login
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const LoginScreen()),
  );

  // Re-check after login
  final updated = context.read<AuthProvider>();

  if (updated.firebaseUser != null &&
      updated.appUser != null &&
      updated.appUser!.isActive) {
    return true;
  }

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text("Your account is deactivated.")),
  );

  return false;
}
