import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_local_guide/screens/login_screen.dart';


class GuidePendingApproval extends StatelessWidget {
  final String uid;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  GuidePendingApproval({Key? key, required this.uid}) : super(key: key);

  Future<void> _refreshApprovalStatus(BuildContext context) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Checking approval status..."),
          duration: Duration(seconds: 1),
          backgroundColor: Color(0xFFF67280).withOpacity(0.7),
        ),
      );

      DocumentSnapshot guideDoc =
          await _firestore.collection('guides').doc(uid).get();

      if (guideDoc.exists) {
        Map<String, dynamic> guideData =
            guideDoc.data() as Map<String, dynamic>;
        bool isApproved = guideData['isApproved'] ?? false;

        if (isApproved) {
          Navigator.pushReplacementNamed(context, '/guide_dashboard',
              arguments: uid);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Your account is still pending approval."),
              backgroundColor: Color(0xFF6C5B7B),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              margin: EdgeInsets.all(10),
            ),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error checking status: ${e.toString()}"),
          backgroundColor: Colors.red[400],
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: EdgeInsets.all(10),
        ),
      );
    }
  }

  Future<void> _signOut(BuildContext context) async {
    try {
      await _auth.signOut();
      // Replace named route navigation with MaterialPageRoute to match AuthWrapper's approach
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => LoginScreen()),
        (Route<dynamic> route) => false,
      );
    } catch (e) {
      // Show error message if sign out fails
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error signing out: ${e.toString()}"),
          backgroundColor: Colors.red[400],
        ),
      );
      // For debugging purposes, print the error
      debugPrint("Sign out error: $e");
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: [Color(0xFFF67280), Color(0xFF6C5B7B)],
          ).createShader(bounds),
          child: Text(
            "Pending Approval",
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 20,
              color: Colors.white,
            ),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFF8B195), Color(0xFFF67280)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: Color(0xFF6C5B7B)),
            onPressed: () => _signOut(context),
            tooltip: "Sign Out",
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFFF8B195),
              Color(0xFFF67280),
              Color(0xFFC06C84),
              Color(0xFF6C5B7B),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [Color(0xFFF67280), Color(0xFF6C5B7B)],
                          ),
                        ),
                        child: Icon(
                          Icons.hourglass_top_rounded,
                          size: 60,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 24),
                      ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: [Color(0xFFF67280), Color(0xFF6C5B7B)],
                        ).createShader(bounds),
                        child: Text(
                          "Account Pending Approval",
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      SizedBox(height: 16),
                      Text(
                        "Your guide application is being reviewed by our team",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Color(0xFF6C5B7B).withOpacity(0.8),
                        ),
                      ),
                      SizedBox(height: 24),
                      Divider(color: Colors.grey[300]),
                      SizedBox(height: 16),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Column(
                          children: [
                            _buildInfoRow(
                              Icons.access_time_rounded,
                              "Processing usually takes 1-2 business days",
                            ),
                            SizedBox(height: 12),
                            _buildInfoRow(
                              Icons.email_rounded,
                              "You'll receive an email once approved",
                            ),
                            SizedBox(height: 12),
                            _buildInfoRow(
                              Icons.help_outline_rounded,
                              "Contact support if pending beyond 3 days",
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 32),
                      Container(
                        width: double.infinity,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFF67280), Color(0xFFC06C84)],
                          ),
                          borderRadius: BorderRadius.circular(25),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0xFFF67280).withOpacity(0.3),
                              blurRadius: 10,
                              offset: Offset(0, 5),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: () => _refreshApprovalStatus(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                          child: Text(
                            "Refresh Status",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: Color(0xFF6C5B7B).withOpacity(0.7),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Color(0xFF6C5B7B).withOpacity(0.8),
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}
