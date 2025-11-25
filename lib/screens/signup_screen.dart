import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:smart_local_guide/widgets/app_theme.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  @override
  _SignupScreenState createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  
  String _countryCode = '+1';
  String? _role;
  bool _isLoading = false;
  bool _obscurePassword = true;
  
  // Hash password for additional security
  String _hashPassword(String password) {
    var bytes = utf8.encode(password);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> _signUp() async {
    // Validate inputs
    if (_role == null) {
      _showErrorSnackBar("Please select a role (Tourist or Guide).");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Create user in Firebase Authentication
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // Send email verification
      await userCredential.user!.sendEmailVerification();

      // Prepare user data
      String hashedPassword = _hashPassword(_passwordController.text.trim());
      Map<String, dynamic> userData = {
        "name": _nameController.text.trim(),
        "email": _emailController.text.trim(),
        "mobile": _countryCode + _mobileController.text.trim(),
        "role": _role,
        "uid": userCredential.user!.uid,
        "hashedPassword": hashedPassword,
        "createdAt": FieldValue.serverTimestamp(),
      };

      // Store user data in Firestore
      await _firestore.collection("users").doc(userCredential.user!.uid).set(userData);

      // Additional role-specific collections
      if (_role == "Tourist") {
        await _firestore.collection("tourists").doc(userCredential.user!.uid).set(userData);
      } else if (_role == "Guide") {
        await _firestore.collection("guides").doc(userCredential.user!.uid).set({
          ...userData,
          "isRegistered": false,
          "status": "pending",
        });
      }

      // Show verification message
      _showSuccessSnackBar("Verification email sent! Please check your inbox.");

      // Navigate to login screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => LoginScreen(
            initialEmail: _emailController.text.trim(),
          ),
        ),
      );

    } on FirebaseAuthException catch (e) {
      _showErrorSnackBar(e.message ?? "Signup failed");
    } catch (e) {
      _showErrorSnackBar(e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Helper methods for showing snackbars
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.successColor,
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
                      // Logo/Header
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
                            size: 40, 
                            color: Colors.white),
                      ),
                      SizedBox(height: 24),
                      
                      // Gradient Title
                      ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: [
                            Color(0xFFF67280),
                            Color(0xFF6C5B7B),
                          ],
                        ).createShader(bounds),
                        child: Text(
                          "Create Account",
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Begin your adventure with us",
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 32),
                      
                      // Name Field
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: "Full Name",
                          labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
                          prefixIcon: Icon(Icons.person, color: Color(0xFFF67280)),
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
                      
                      // Email Field
                      TextField(
                        controller: _emailController,
                        decoration: InputDecoration(
                          labelText: "Email",
                          labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
                          prefixIcon: Icon(Icons.email, color: Color(0xFFF67280)),
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            vertical: 16, horizontal: 20),
                        ),
                        keyboardType: TextInputType.emailAddress,
                      ),
                      SizedBox(height: 20),
                      
                      // Phone Field
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.grey[50],
                        ),
                        child: IntlPhoneField(
                          controller: _mobileController,
                          decoration: InputDecoration(
                            labelText: "Mobile Number",
                            labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.transparent,
                          ),
                          initialCountryCode: 'US',
                          onCountryChanged: (country) {
                            setState(() {
                              _countryCode = '+${country.dialCode}';
                            });
                          },
                        ),
                      ),
                      SizedBox(height: 20),
                      
                      // Password Field with toggle
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: "Password",
                          labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
                          prefixIcon: Icon(Icons.lock, color: Color(0xFFF67280)),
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
                      SizedBox(height: 20),
                      
                      // Role Dropdown
                      InputDecorator(
                        decoration: InputDecoration(
                          labelText: "Select Role",
                          labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _role,
                            isDense: true,
                            isExpanded: true,
                            icon: Icon(Icons.arrow_drop_down, 
                                color: Color(0xFF6C5B7B)),
                            items: ['Tourist', 'Guide'].map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(value,
                                    style: TextStyle(color: Colors.black87)),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                _role = newValue;
                              });
                            },
                          ),
                        ),
                      ),
                      SizedBox(height: 32),
                      
                      // Sign Up Button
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
                          onPressed: _signUp,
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
                                      "SIGN UP",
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
                      
                      // Login Link
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("Already have an account? ",
                              style: TextStyle(color: Colors.grey[700])),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => LoginScreen()),
                              );
                            },
                            child: Text(
                              "Login",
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
}