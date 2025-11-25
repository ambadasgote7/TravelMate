import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_local_guide/screens/login_screen.dart' as login;
import 'package:smart_local_guide/screens/tourist_dashboard.dart';
import 'package:smart_local_guide/screens/guide_dashboard.dart' as dashboard;
import 'package:smart_local_guide/screens/guide_registration.dart'
    as registration;
import 'package:smart_local_guide/screens/guide_pending_approval.dart'
    as pending;
import 'package:smart_local_guide/screens/admin_dashboard.dart';

class AuthWrapper extends StatefulWidget {
  @override
  _AuthWrapperState createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkAuthState();
  }

  Future<void> _checkAuthState() async {
    _auth.authStateChanges().listen((User? user) async {
      if (user != null) {
        // Reload user to get latest verification status
        await user.reload();

        // Check email verification
        if (!user.emailVerified) {
          await _auth.signOut();
          setState(() {
            _isLoading = false;
          });
          return;
        }

        // Check for admin
        if (user.email == 'admin@example.com') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => AdminDashboard()),
          );
          return;
        }

        // Get user document
        DocumentSnapshot userDoc =
            await _firestore.collection('users').doc(user.uid).get();

        if (!userDoc.exists) {
          await _auth.signOut();
          setState(() {
            _isLoading = false;
          });
          return;
        }

        // Extract user data
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        String role = userData['role'];

        // Create UserModel
        UserModel userModel = UserModel(
          uid: user.uid,
          name: userData['name'],
          email: userData['email'],
          mobile: userData['mobile'],
          isVerified: user.emailVerified,
        );

        // Route based on role
        if (role == 'Tourist') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  TouristDashboard(user: userModel), // Pass user here
            ),
          );
        } else if (role == 'Guide') {
          // Additional guide-specific routing
          DocumentSnapshot guideDoc =
              await _firestore.collection('guides').doc(user.uid).get();

          if (guideDoc.exists) {
            Map<String, dynamic> guideData =
                guideDoc.data() as Map<String, dynamic>;
            bool isRegistered = guideData['isRegistered'] ?? false;
            String status = guideData['status'] ?? 'pending';

            if (!isRegistered) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      registration.GuideRegistration(uid: user.uid),
                ),
              );
            } else if (status == 'pending') {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      pending.GuidePendingApproval(uid: user.uid),
                ),
              );
            } else if (status == 'approved') {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      dashboard.GuideDashboard(), // Also pass user if needed
                ),
              );
            }
          }
        }
      } else {
        // No user signed in
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          )
        : login.LoginScreen();
  }
}
