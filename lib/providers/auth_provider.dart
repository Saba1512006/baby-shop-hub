// lib/providers/auth_provider.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final _auth = AuthService();

  User? firebaseUser;
  AppUser? appUser;

  AuthProvider() {
    init();
  }

  // ----------------------------------------------------
  // LISTEN AUTH CHANGES
  // ----------------------------------------------------
  void init() {
    _auth.authState.listen((User? user) async {
      firebaseUser = user;

      if (user != null) {
        await loadUser(user.uid);
      } else {
        appUser = null;
        notifyListeners();
      }
    });
  }

  // ----------------------------------------------------
  // LOAD USER
  // ----------------------------------------------------
  Future<void> loadUser(String uid) async {
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();

      if (doc.exists) {
        appUser = AppUser.fromMap(uid, doc.data()!);

        // SYNC EMAIL IF CHANGED (Self-healing)
        // If Firebase Auth email is different from Firestore email, update Firestore
        if (firebaseUser != null && 
            firebaseUser!.email != null && 
            appUser!.email != firebaseUser!.email) {
          
          debugPrint("Syncing email: ${appUser!.email} -> ${firebaseUser!.email}");
          
          await FirebaseFirestore.instance.collection('users').doc(uid).update({
            'email': firebaseUser!.email
          });
          
          // Update local model
          appUser = appUser!.copyWith(email: firebaseUser!.email);
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint("Load user error: $e");
    }
  }

  // ----------------------------------------------------
  // SIGNUP (with full profile fields)
  // ----------------------------------------------------
 Future<String?> signup(
  String fullName,
  String email,
  String password, {
  String phone = '',
  String gender = '',
  DateTime? dob,
  String city = '',
  String country = '',
}) async {
  try {
    // CREATE USER — Firebase checks duplicate email
    final userCred = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);

    final uid = userCred.user!.uid;

    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'name': fullName,
      'email': email,
      'address': '',
      'phone': phone,
      'gender': gender,
      'dob': dob != null ? Timestamp.fromDate(dob) : null,
      'city': city,
      'country': country,
      'addressList': [],
      'paymentMethods': [],
      'createdAt': Timestamp.now(),
      'isAdmin': false,
      'isActive': true,
      'lastActive': Timestamp.now(),
    });

    return null; // SUCCESS

  } on FirebaseAuthException catch (e) {
    if (e.code == 'email-already-in-use') {
      // HANDLE RE-SIGNUP FOR DELETED USERS
      try {
        // Attempt to sign in with the provided credentials
        final cred = await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: email, password: password);
        
        final uid = cred.user!.uid;
        final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();

        if (!doc.exists) {
          // User exists in Auth but not in Firestore (Deleted User) -> RECREATE
          await FirebaseFirestore.instance.collection('users').doc(uid).set({
            'name': fullName,
            'email': email,
            'address': '',
            'phone': phone,
            'gender': gender,
            'dob': dob != null ? Timestamp.fromDate(dob) : null,
            'city': city,
            'country': country,
            'addressList': [],
            'paymentMethods': [],
            'createdAt': Timestamp.now(),
            'isAdmin': false,
            'isActive': true,
            'lastActive': Timestamp.now(),
          });
          return null; // SUCCESS (Re-signup)
        } else {
          // User exists in both -> Real duplicate error
          return "email-already-in-use";
        }
      } catch (signInError) {
        // If password is wrong or other sign-in error, return original error
        return e.code;
      }
    }
    return e.code;
  } catch (e) {
    return "unknown-error";
  }
}

// -------------------UPDATE EMAIL -------------------------------

Future<String?> updateEmail(String newEmail, String password) async {
  try {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return "not-logged-in";
    if (user.email == null) return "no-email-found";

    if (user.email == newEmail) {
      return "New email cannot be the same as current email";
    }

    // Re-authenticate user
    final cred = EmailAuthProvider.credential(
      email: user.email!,
      password: password,
    );

    await user.reauthenticateWithCredential(cred);

    try {
      // Try direct update first
      await user.updateEmail(newEmail);
    } on FirebaseAuthException catch (e) {
      // If direct update fails because verification is required
      if (e.code == 'requires-recent-login' || e.message?.contains('verify') == true) {
        await user.verifyBeforeUpdateEmail(newEmail);
        return "Verification email sent to $newEmail. Please verify to complete update.";
      }
      rethrow; // Rethrow other errors to be caught below
    }

    // Firestore update (only if direct update worked immediately)
    if (user.email == newEmail) {
       await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .update({"email": newEmail});
       await loadUser(user.uid);
       notifyListeners();
    }

    return null; // success

  } on FirebaseAuthException catch (e) {
    if (e.code == "wrong-password") return "Wrong password";
    if (e.code == "requires-recent-login") {
      return "Please login again to change email.";
    }
    if (e.code == "email-already-in-use") return "Email already in use";
    if (e.code == "invalid-email") return "Invalid email address";
    return e.message ?? e.code;
  } catch (e) {
    return "Something went wrong: $e";
  }
}

// -------------------UPDATE Password -------------------------------

Future<String?> updatePassword(String oldPass, String newPass) async {
  try {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return "not-logged-in";
    if (user.email == null) return "no-email-found";

    if (oldPass == newPass) {
      return "New password cannot be the same as old password";
    }

    // Re-authenticate user
    final cred = EmailAuthProvider.credential(
      email: user.email!,
      password: oldPass,
    );

    await user.reauthenticateWithCredential(cred);

    // Update new password
    await user.updatePassword(newPass);

    return null; // success

  } on FirebaseAuthException catch (e) {
    if (e.code == "wrong-password") return "Wrong current password";
    if (e.code == "weak-password") return "Password too weak";
    if (e.code == "requires-recent-login") {
      return "Please login again to change password.";
    }
    return e.message ?? e.code;
  } catch (e) {
    return "Something went wrong";
  }
}



  // ----------------------------------------------------
  // LOGIN
  // ----------------------------------------------------
  Future<String?> login(String email, String password) async {
    try {
      final cred = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      final uid = cred.user!.uid;

      final doc = await FirebaseFirestore.instance
          .collection("users")
          .doc(uid)
          .get();

      if (!doc.exists) {
        await FirebaseAuth.instance.signOut();
        return "user-not-found";
      }

      final data = doc.data()!;

      if (data["isActive"] == false) {
        await FirebaseAuth.instance.signOut();
        return "deactivated";
      }

      await doc.reference.update({
        "lastActive": Timestamp.fromDate(DateTime.now())
      });

      // SYNC EMAIL IF CHANGED (Self-healing)
      if (cred.user?.email != null && data['email'] != cred.user!.email) {
        debugPrint("Syncing email on login: ${data['email']} -> ${cred.user!.email}");
        await doc.reference.update({'email': cred.user!.email});
        data['email'] = cred.user!.email; // Update local data map before creating AppUser
      }

      appUser = AppUser.fromMap(uid, data);
      firebaseUser = cred.user;

      notifyListeners();
      return null;

    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      return "unknown";
    }
  }

  // ----------------------------------------------------
  // PASSWORD RESET
  // ----------------------------------------------------
  Future<String?> sendPasswordResetEmail(String email) async {
  try {
    // FIRST CHECK IF USER EXISTS IN FIRESTORE
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .where('email', isEqualTo: email)
        .get();

    if (snap.docs.isEmpty) {
      return "user-not-found";
    }

    // THEN SEND RESET EMAIL
    await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
    return null;
  } on FirebaseAuthException catch (e) {
    return e.code;
  } catch (e) {
    return "unknown";
  }
}

  // ----------------------------------------------------
  // ADMIN CHECK
  // ----------------------------------------------------
  bool get isAdmin => appUser?.isAdmin == true;

  // ----------------------------------------------------
  // LOGOUT
  // ----------------------------------------------------
  Future<void> logout() async {
    await _auth.logout();
    firebaseUser = null;
    appUser = null;
    notifyListeners();
  }


  

  // ----------------------------------------------------
// UPDATE PROFILE
// ----------------------------------------------------
Future<void> updateProfile(Map<String, dynamic> data) async {
  if (firebaseUser == null) return;

  // Convert DOB
  if (data.containsKey("dob") && data["dob"] is DateTime) {
    data["dob"] = Timestamp.fromDate(data["dob"]);
  }

  // Update Firestore
  await FirebaseFirestore.instance
      .collection('users')
      .doc(firebaseUser!.uid)
      .update(data);

  // Update local model instantly (UI smooth ho jaye)
  appUser = appUser!.copyWith(
    name: data["name"],
    phone: data["phone"],
    gender: data["gender"],
    city: data["city"],
    country: data["country"],
    dob: data["dob"] is Timestamp ? (data["dob"] as Timestamp).toDate() : null,
    imageUrl: data["imageUrl"] ?? appUser!.imageUrl,
  );

  notifyListeners();

  // Also refresh from Firestore
  await loadUser(firebaseUser!.uid);
}

  // ----------------------------------------------------
  // UPDATE ADDRESS LIST
  // ----------------------------------------------------
  Future<void> updateAddressList(List<Map<String, dynamic>> list) async {
    if (firebaseUser == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(firebaseUser!.uid)
        .update({"addressList": list});

    await loadUser(firebaseUser!.uid);
  }
}
