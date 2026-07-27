// lib/screens/signup_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();
  final phone = TextEditingController();

  final _form = GlobalKey<FormState>();
  bool loading = false;

  bool _passwordVisible = false;

  String _mapFirebaseError(String err) {
    if (err.contains('email-already-in-use'))
      return "This email is already registered.";
    if (err.contains('invalid-email')) return "Invalid email format.";
    if (err.contains('weak-password')) return "Password is too weak.";
    return "Signup failed. Try again.";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          color: Color(0xFFF5F7FB),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                children: [
                  // Back Button
                  Align(
                    alignment: Alignment.topLeft,
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.black54,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Main Card
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4A90E2).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person_add_rounded,
                                color: Color(0xFF4A90E2),
                                size: 36,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          const Text(
                            "Create Account",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2D3436),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Join BabyShopHub today ❤️",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 32),

                          // Fields
                          _label("Full Name"),
                          _field(
                            controller: name,
                            hint: "Enter your full name",
                            icon: Icons.person_outline_rounded,
                            validator: (v) {
                              if (v == null || v.isEmpty)
                                return "Name is required";
                              if (!RegExp(r"^[a-zA-Z ]+$").hasMatch(v)) {
                                return "Only alphabets allowed";
                              }
                              if (v.length < 3) return "At least 3 characters";
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          _label("Email Address"),
                          _field(
                            controller: email,
                            hint: "example@mail.com",
                            icon: Icons.email_outlined,
                            keyboard: TextInputType.emailAddress,
                            validator: (v) {
                              if (v == null || v.isEmpty)
                                return "Email is required";
                              if (!RegExp(
                                r"^[a-zA-Z0-9._%+-]{4,}@[a-z0-9.-]+\.[a-z]{2,4}$",
                              ).hasMatch(v)) {
                                return "Enter valid email (min 4 chars before @)";
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          _label("Phone Number"),
                          _field(
                            controller: phone,
                            hint: "03XXXXXXXXX",
                            icon: Icons.phone_outlined,
                            keyboard: TextInputType.phone,
                            maxLen: 11,
                            validator: (v) {
                              if (v == null || v.isEmpty)
                                return "Phone is required";
                              if (!RegExp(r"^03\d{9}$").hasMatch(v)) {
                                return "Use format 03XXXXXXXXX";
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          _label("Password"),
                          _field(
                            controller: pass,
                            hint: "••••••••",
                            icon: Icons.lock_outline_rounded,
                            obscure: !_passwordVisible,
                            suffix: IconButton(
                              icon: Icon(
                                _passwordVisible
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                color: Colors.grey.shade600,
                              ),
                              onPressed: () {
                                setState(() {
                                  _passwordVisible = !_passwordVisible;
                                });
                              },
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return "Password is required";
                              if (v.length < 6) return "Min 6 characters required";
                              if (!RegExp(r'^(?=.*[a-z])(?=.*[A-Z])').hasMatch(v)) {
                                return "Must contain Upper & Lower case letters";
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 40),

                          // Signup Button
                          Container(
                            height: 58,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              color: const Color(0xFF3A86FF),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF3A86FF,
                                  ).withOpacity(0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: loading
                                  ? null
                                  : () async {
                                      if (!_form.currentState!.validate())
                                        return;
                                      setState(() => loading = true);

                                      final err = await context
                                          .read<AuthProvider>()
                                          .signup(
                                            name.text.trim(),
                                            email.text.trim(),
                                            pass.text.trim(),
                                            phone: phone.text.trim(),
                                          );

                                      setState(() => loading = false);

                                      if (err != null) {
                                        final msg = _mapFirebaseError(err);
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(msg),
                                            backgroundColor: Colors.redAccent,
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        );
                                      } else {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: const Text(
                                              "Account created successfully!",
                                            ),
                                            backgroundColor: Colors.green,
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        );
                                        Navigator.pop(context);
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: loading
                                  ? const SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : const Text(
                                      "Create Account",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Login Link
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Already have an account? ",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: const Text(
                                  "Login",
                                  style: TextStyle(
                                    color: Color(0xFF4A90E2),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // LABEL WIDGET
  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade700,
          fontSize: 14,
        ),
      ),
    );
  }

  // FIELD WIDGET
  Widget _field({
  required TextEditingController controller,
  required String hint,
  required IconData icon,
  TextInputType keyboard = TextInputType.text,
  bool obscure = false,
  int? maxLen,
  String? Function(String?)? validator,
  Widget? suffix, // 👈 Add this
}) {
  return TextFormField(
    controller: controller,
    obscureText: obscure,
    keyboardType: keyboard,
    maxLength: maxLen,
    validator: validator,
    style: const TextStyle(fontWeight: FontWeight.w500),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400),
      counterText: "",
      prefixIcon: Icon(
        icon,
        color: const Color(0xFF4A90E2).withOpacity(0.8),
        size: 22,
      ),

      // 👇 Add suffix icon support
      suffixIcon: suffix,

      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF4A90E2), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
    ),
  );
}

}
