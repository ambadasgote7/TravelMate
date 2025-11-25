import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_local_guide/screens/admin_login_screen.dart';
import 'package:smart_local_guide/screens/forgot_password.dart';
import 'package:smart_local_guide/widgets/app_theme.dart';
import 'package:smart_local_guide/screens/tourist_dashboard.dart';
import 'package:smart_local_guide/screens/guide_dashboard.dart' as dashboard;
import 'package:smart_local_guide/screens/guide_registration.dart';
import 'package:smart_local_guide/screens/guide_pending_approval.dart'
    as pending;
import 'package:smart_local_guide/screens/admin_dashboard.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  final String? initialEmail;

  const LoginScreen({Key? key, this.initialEmail}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    // Pre-fill email if passed from signup screen
    if (widget.initialEmail != null) {
      _emailController.text = widget.initialEmail!;
    }
  }

  Future<void> _login() async {
    setState(() => _isLoading = true);

    try {
      // Authenticate user
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // Reload user to get latest email verification status
      await userCredential.user!.reload();

      // Check email verification
      if (!userCredential.user!.emailVerified) {
        await _auth.signOut();
        _showErrorSnackBar("Please verify your email. Check your inbox.");
        return;
      }

      // Check for admin
      if (userCredential.user!.email == 'admin@example.com') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AdminDashboard()),
        );
        return;
      }

      // Get user document
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userCredential.user!.uid)
          .get();

      if (!userDoc.exists) {
        _showErrorSnackBar("User profile not found.");
        return;
      }

      // Extract user role
      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
      String role = userData['role'];

      // Create UserModel
      UserModel userModel = UserModel(
        uid: userCredential.user!.uid,
        name: userData['name'],
        email: userData['email'],
        mobile: userData['mobile'],
        isVerified: userCredential.user!.emailVerified,
      );

      // Route based on role
      if (role == 'Tourist') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (context) => TouristDashboard(user: userModel)),
        );
      } else if (role == 'Guide') {
        // Additional guide-specific routing
        DocumentSnapshot guideDoc = await _firestore
            .collection('guides')
            .doc(userCredential.user!.uid)
            .get();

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
                    GuideRegistration(uid: userCredential.user!.uid),
              ),
            );
          } else if (status == 'pending') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    pending.GuidePendingApproval(uid: userCredential.user!.uid),
              ),
            );
          } else if (status == 'approved') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => dashboard.GuideDashboard(),
              ),
            );
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      _showErrorSnackBar("Login failed: ${e.toString()}");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _handleAuthError(FirebaseAuthException e) {
    String errorMessage = "Login failed";
    switch (e.code) {
      case 'user-not-found':
        errorMessage = "No user found with this email.";
        break;
      case 'wrong-password':
        errorMessage = "Incorrect password.";
        break;
      case 'too-many-requests':
        errorMessage = "Too many login attempts. Please try again later.";
        break;
      default:
        errorMessage = e.message ?? "Login failed";
    }
    _showErrorSnackBar(errorMessage);
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF8B195), // Peach
              Color(0xFFF67280), // Coral
              Color(0xFFC06C84), // Warm purple
              Color(0xFF6C5B7B), // Deep purple
            ],
            stops: [0.1, 0.4, 0.7, 1],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              margin: EdgeInsets.all(24),
              constraints: BoxConstraints(maxWidth: 500),
              child: Card(
                elevation: 16,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(0.9),
                        Colors.white.withOpacity(0.95),
                      ],
                    ),
                  ),
                  padding: EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Logo and Title
                      Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFF67280),
                              Color(0xFF6C5B7B),
                            ],
                          ),
                        ),
                        child: Icon(Icons.travel_explore,
                            size: 40, color: Colors.white),
                      ),
                      SizedBox(height: 24),

                      ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: [
                            Color(0xFFF67280),
                            Color(0xFF6C5B7B),
                          ],
                        ).createShader(bounds),
                        child: Text(
                          "Welcome Back!",
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Your adventure starts here",
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 32),

                      // Email Field
                      TextField(
                        controller: _emailController,
                        decoration: InputDecoration(
                          labelText: "Email",
                          labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
                          prefixIcon:
                              Icon(Icons.email, color: Color(0xFFF67280)),
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                              vertical: 16, horizontal: 20),
                        ),
                      ),
                      SizedBox(height: 20),

                      // Password Field with visibility toggle
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: "Password",
                          labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
                          prefixIcon:
                              Icon(Icons.lock, color: Color(0xFFF67280)),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Color(0xFF6C5B7B),
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                              vertical: 16, horizontal: 20),
                        ),
                      ),
                      SizedBox(height: 16),

                      // Forgot Password and Admin Login
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => ForgotPassword()),
                              );
                            },
                            child: Text(
                              "Forgot Password?",
                              style: TextStyle(
                                color: Color(0xFFF67280),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => AdminLoginScreen()),
                              );
                            },
                            child: Text(
                              "Admin Login",
                              style: TextStyle(
                                color: Color(0xFF6C5B7B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24),

                      // Login Button
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFF67280),
                              Color(0xFFC06C84),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0xFFF67280).withOpacity(0.3),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            child: Center(
                              child: _isLoading
                                  ? SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      "LOGIN",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 24),

                      // Sign Up
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "New to Smart Guide? ",
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => SignupScreen()),
                              );
                            },
                            child: Text(
                              "Create Account",
                              style: TextStyle(
                                color: Color(0xFF6C5B7B),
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
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSocialIcon(IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.1),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Icon(icon, color: color),
    );
  }
}
