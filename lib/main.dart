import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/delete_account_screen.dart';
import 'screens/login_screen.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/wishlist_provider.dart';

import 'package:device_preview/device_preview.dart';
import 'screens/auth_gate.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    DevicePreview(
      enabled: true, // Device Preview ON
      builder: (context) => const BabyShopHub(),
    ),
  );
}

class BabyShopHub extends StatelessWidget {
  const BabyShopHub({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..init()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => WishlistProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,

        // 🔥 VERY IMPORTANT
        useInheritedMediaQuery: true,
        builder: (context, child) {
          return DevicePreview.appBuilder(context, _CartInit(child: child));
        },

        title: 'BabyShopHub',

        theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),

        routes: {
          '/': (context) => const SplashScreen(),
          '/home': (context) => const AuthGate(),

          // ⭐ Add these
          '/login': (context) => const LoginScreen(),
          '/deleteAccount': (context) => const DeleteAccountScreen(),
        },
      ),
    );
  }
}

class _CartInit extends StatefulWidget {
  final Widget? child;
  const _CartInit({this.child});

  @override
  State<_CartInit> createState() => _CartInitState();
}

class _CartInitState extends State<_CartInit> {
  String? _lastUid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      _lastUid = auth.firebaseUser?.uid;
      context.read<CartProvider>().loadCart(_lastUid);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, child) {
        final currentUid = auth.firebaseUser?.uid;

        // Detect Logout or User Switch
        if (currentUid != _lastUid) {
          _lastUid = currentUid;
          // Defer update to next frame to avoid build conflicts
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (currentUid != null) {
              // User Logged In -> MERGE
              context.read<CartProvider>().mergeCart(currentUid);
            } else {
              // User Logged Out -> LOAD LOCAL
              context.read<CartProvider>().loadCart(null);
            }
          });
        }

        return widget.child ?? const SizedBox();
      },
    );
  }
}
