// lib/screens/auth_gate.dart
import 'package:flutter/material.dart';
import 'home_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    // App ALWAYS starts at HomeScreen
    return const HomeScreen();
  }
}
