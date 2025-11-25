import 'dart:convert'; // For jsonEncode
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


class GuideRegistrationRequests extends StatefulWidget {
  const GuideRegistrationRequests({Key? key}) : super(key: key);

  @override
  State<GuideRegistrationRequests> createState() =>
      _GuideRegistrationRequestsState();
}

class _GuideRegistrationRequestsState extends State<GuideRegistrationRequests> {
  bool _isProcessing = false;
  final Map<String, Map<String, dynamic>> _pricingData = {};

  // Gradient colors
  final List<Color> _gradientColors = [
    const Color(0xFFF8B195),
    const Color(0xFFF67280),
    const Color(0xFFC06C84),
    const Color(0xFF6C5B7B),
  ];

  void _showSuccessSnackbar() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Email sent successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackbar(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Failed to send email: $error'),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _sendEmail({
    required String email,
    required String fullName,
    required bool isApproved,
    int? hourlyRate,
    int? minHours,
  }) async {
    await dotenv.load();
    const brevoUrl = 'https://api.brevo.com/v3/smtp/email';

    try {
      final response = await http.post(
        Uri.parse(brevoUrl),
        headers: {
          'accept': 'application/json',
          'api-key': dotenv.get('BREVO_API_KEY'),
          'content-type': 'application/json',
        },
        body: jsonEncode({
          'sender': {
            'name': dotenv.get('BREVO_SENDER_NAME'),
            'email': dotenv.get('BREVO_SENDER_EMAIL'),
          },
          'to': [
            {'email': email, 'name': fullName}
          ],
          'subject': isApproved
              ? '🎉 Congratulations $fullName! Approval Notice'
              : 'Application Status Update',
          'htmlContent': isApproved
              ? '''
              <div style="font-family: Arial; max-width: 600px;">
                <h2>Welcome $fullName!</h2>
                <p>Hourly Rate: ₹${hourlyRate ?? 500}</p>
                <p>Minimum Hours: ${minHours ?? 1}</p>
              </div>
            '''
              : '<p>Thank you for applying</p>',
        }),
      );

      if (response.statusCode == 201) {
        _showSuccessSnackbar();
      } else {
        throw Exception('Failed to send email: ${response.body}');
      }
    } catch (e) {
      debugPrint('Email error: $e');
      _showErrorSnackbar(e.toString());
    }
  }

  Future<void> _approveRequest(String userId, Map<String, dynamic> data) async {
    setState(() => _isProcessing = true);

    try {
      final pricing = _pricingData[userId] ??
          {'hourlyRate': 500, 'currency': 'INR', 'minHours': 1};

      final batch = FirebaseFirestore.instance.batch();

      // Update verified_guides
      final verifiedGuideRef =
          FirebaseFirestore.instance.collection('verified_guides').doc(userId);

      batch.set(verifiedGuideRef, {
        ...data,
        'uid': userId,
        'status': 'approved',
        'verificationDate': FieldValue.serverTimestamp(),
        'verifiedBy': FirebaseAuth.instance.currentUser?.uid,
        'pricing': pricing,
        'availability': 'available',
      });

      // Update guides collection
      final guideRef =
          FirebaseFirestore.instance.collection('guides').doc(userId);

      batch.set(
          guideRef,
          {
            'uid': userId,
            'status': 'approved',
            'verificationDate': FieldValue.serverTimestamp(),
            'isVerified': true,
            'pricing': pricing,
            'availability': 'available',
          },
          SetOptions(merge: true));

      // Delete the request
      batch.delete(FirebaseFirestore.instance
          .collection('guide_registration_requests')
          .doc(userId));

      await batch.commit();

      // Send approval email
      await _sendEmail(
        email: data['email'] ?? '',
        fullName: data['fullName'] ?? 'Guide',
        isApproved: true,
        hourlyRate: pricing['hourlyRate'],
        minHours: pricing['minHours'],
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Guide approved and notified'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _rejectRequest(
      String userId, String? email, String? fullName) async {
    setState(() => _isProcessing = true);

    try {
      final batch = FirebaseFirestore.instance.batch();

      // Update guides collection
      final guideRef =
          FirebaseFirestore.instance.collection('guides').doc(userId);

      batch.set(
          guideRef,
          {
            'status': 'rejected',
            'rejectionDate': FieldValue.serverTimestamp(),
            'rejectedBy': FirebaseAuth.instance.currentUser?.uid,
            'isVerified': false,
          },
          SetOptions(merge: true));

      // Delete the request
      batch.delete(FirebaseFirestore.instance
          .collection('guide_registration_requests')
          .doc(userId));

      await batch.commit();

      // Send rejection email if email exists
      if (email?.isNotEmpty ?? false) {
        await _sendEmail(
          email: email!,
          fullName: fullName ?? 'Guide',
          isApproved: false,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Guide rejected and notified'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showIdProof(BuildContext context, String? idProofUrl) {
    if (idProofUrl == null || idProofUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID proof URL is not available'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'ID Verification',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF6C5B7B),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  height: 300,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      idProofUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                                : null,
                            color: const Color(0xFFF67280),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error, color: Colors.red, size: 50),
                              SizedBox(height: 8),
                              Text('Failed to load image')
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C5B7B),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Close',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showPricingDialog(
      BuildContext context, String userId, Map<String, dynamic> data) async {
    final hourlyRateController = TextEditingController(
        text: (_pricingData[userId]?['hourlyRate'] ?? 500).toString());
    final minHoursController = TextEditingController(
        text: (_pricingData[userId]?['minHours'] ?? 1).toString());

    await showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Set Guide Pricing',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _gradientColors.last,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: hourlyRateController,
                    decoration: InputDecoration(
                      labelText: 'Hourly Rate (INR)',
                      labelStyle: TextStyle(color: _gradientColors[2]),
                      border: InputBorder.none,
                      prefixText: '₹',
                      prefixStyle: TextStyle(
                        color: _gradientColors[2],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: _gradientColors[3]),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: minHoursController,
                    decoration: InputDecoration(
                      labelText: 'Minimum Hours',
                      labelStyle: TextStyle(color: _gradientColors[2]),
                      border: InputBorder.none,
                    ),
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: _gradientColors[3]),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: _gradientColors[1],
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _gradientColors.last,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                      ),
                      onPressed: () {
                        final hourlyRate =
                            int.tryParse(hourlyRateController.text) ?? 500;
                        final minHours =
                            int.tryParse(minHoursController.text) ?? 1;

                        setState(() {
                          _pricingData[userId] = {
                            'hourlyRate': hourlyRate,
                            'currency': 'INR',
                            'minHours': minHours
                          };
                        });

                        Navigator.pop(context);
                        _showApproveConfirmation(context, userId, data);
                      },
                      child: const Text(
                        'Confirm & Approve',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _gradientColors,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: _isProcessing
            ? const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                ),
              )
            : CustomScrollView(
                slivers: [
                  SliverAppBar(
                    title: const Text(
                      'Guide Registration Requests',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    centerTitle: true,
                    pinned: true,
                    expandedHeight: 120,
                    flexibleSpace: FlexibleSpaceBar(
                      background: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _gradientColors,
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('guide_registration_requests')
                          .where('status', isEqualTo: 'pending')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const SliverFillRemaining(
                            child: Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                          );
                        }

                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return SliverFillRemaining(
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    size: 60,
                                    color: Colors.white.withOpacity(0.8),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No pending requests',
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.white.withOpacity(0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        final requests = snapshot.data!.docs;

                        return SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final request = requests[index];
                              final data =
                                  request.data() as Map<String, dynamic>;
                              final userId = request.id;

                              final fullName =
                                  data['fullName'] as String? ?? 'No Name';
                              final email = data['email'] as String? ?? '';
                              final phone = data['phoneNumber'] as String? ??
                                  'Not provided';
                              final city =
                                  data['city'] as String? ?? 'Not provided';
                              final country =
                                  data['country'] as String? ?? 'Not provided';
                              final paymentMethod =
                                  data['paymentMethod'] as String? ??
                                      'Not specified';
                              final accountDetails =
                                  data['accountDetails'] as String? ??
                                      'Not provided';
                              final yearsOfExperience =
                                  data['yearsOfExperience']?.toString() ?? '0';
                              final idProofUrl = data['idProofUrl'] as String?;
                              final dateOfBirth =
                                  data['dateOfBirth'] is Timestamp
                                      ? _formatTimestamp(data['dateOfBirth'])
                                      : 'Not provided';
                              final gender =
                                  data['gender'] as String? ?? 'Not specified';
                              final idProofType =
                                  data['idProofType'] as String? ??
                                      'Not specified';
                              final idProofNumber =
                                  data['idProofNumber'] as String? ??
                                      'Not specified';
                              final agreeToTerms =
                                  data['agreeToTerms'] as bool? ?? false;

                              String languagesString = 'None';
                              if (data['languages'] is List &&
                                  (data['languages'] as List).isNotEmpty) {
                                try {
                                  languagesString = (data['languages'] as List)
                                      .map((lang) => lang is Map
                                          ? (lang['name'] ?? 'Unknown')
                                          : 'Unknown')
                                      .join(', ');
                                } catch (e) {
                                  languagesString = 'Error parsing languages';
                                }
                              }

                              String tourLocationsString = 'None';
                              if (data['tourLocations'] is List &&
                                  (data['tourLocations'] as List).isNotEmpty) {
                                try {
                                  tourLocationsString = (data['tourLocations']
                                          as List)
                                      .map(
                                          (loc) => loc?.toString() ?? 'Unknown')
                                      .join(', ');
                                } catch (e) {
                                  tourLocationsString =
                                      'Error parsing locations';
                                }
                              }

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Card(
                                  elevation: 4,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  color: const Color(0xFAFAFA).withOpacity(0.9),
                                  shadowColor: Colors.black.withOpacity(0.2),
                                  child: ExpansionTile(
                                    title: Text(
                                      fullName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF6C5B7B),
                                      ),
                                    ),
                                    subtitle: Text(
                                      'Submitted: ${_formatTimestamp(data['submittedAt'])}',
                                      style: TextStyle(color: Colors.grey[600]),
                                    ),
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            _buildInfoRow(
                                                Icons.email, 'Email', email),
                                            _buildInfoRow(
                                                Icons.phone, 'Phone', phone),
                                            _buildInfoRow(Icons.location_city,
                                                'City', city),
                                            _buildInfoRow(
                                                Icons.flag, 'Country', country),
                                            const SizedBox(height: 8),
                                            const Divider(
                                              color: Colors.black12,
                                              thickness: 1,
                                            ),
                                            const SizedBox(height: 8),
                                            _buildInfoRow(Icons.cake,
                                                'Date of Birth', dateOfBirth),
                                            _buildInfoRow(
                                                Icons.person, 'Gender', gender),
                                            const SizedBox(height: 8),
                                            const Divider(
                                              color: Colors.black12,
                                              thickness: 1,
                                            ),
                                            const SizedBox(height: 8),
                                            _buildInfoRow(Icons.language,
                                                'Languages', languagesString),
                                            _buildInfoRow(
                                                Icons.location_on,
                                                'Tour Locations',
                                                tourLocationsString),
                                            _buildInfoRow(
                                                Icons.history,
                                                'Experience',
                                                '$yearsOfExperience years'),
                                            const SizedBox(height: 8),
                                            const Divider(
                                              color: Colors.black12,
                                              thickness: 1,
                                            ),
                                            const SizedBox(height: 8),
                                            _buildInfoRow(
                                                Icons.payment,
                                                'Payment Method',
                                                paymentMethod),
                                            _buildInfoRow(
                                                Icons.account_balance,
                                                'Account Details',
                                                accountDetails),
                                            _buildInfoRow(Icons.badge,
                                                'ID Proof Type', idProofType),
                                            _buildInfoRow(
                                                Icons.numbers,
                                                'ID Proof Number',
                                                idProofNumber),
                                            _buildInfoRow(
                                                Icons.check_circle,
                                                'Terms Agreed',
                                                agreeToTerms ? 'Yes' : 'No'),
                                            const SizedBox(height: 16),
                                            if (idProofUrl != null &&
                                                idProofUrl.isNotEmpty)
                                              SizedBox(
                                                width: double.infinity,
                                                child: ElevatedButton.icon(
                                                  icon: const Icon(Icons.badge,
                                                      size: 20),
                                                  label: const Text(
                                                      'View ID Proof'),
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        const Color(0xFF6C5B7B),
                                                    foregroundColor:
                                                        Colors.white,
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                    ),
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        vertical: 14),
                                                  ),
                                                  onPressed: () {
                                                    _showIdProof(
                                                        context, idProofUrl);
                                                  },
                                                ),
                                              ),
                                            const SizedBox(height: 16),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: OutlinedButton.icon(
                                                    icon: const Icon(
                                                        Icons.close,
                                                        size: 20),
                                                    label: const Text('Reject'),
                                                    style: OutlinedButton
                                                        .styleFrom(
                                                      foregroundColor:
                                                          const Color(
                                                              0xFFF67280),
                                                      side: const BorderSide(
                                                          color: Color(
                                                              0xFFF67280)),
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(12),
                                                      ),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          vertical: 14),
                                                    ),
                                                    onPressed: () =>
                                                        _showRejectConfirmation(
                                                            context,
                                                            userId,
                                                            email,
                                                            fullName),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: ElevatedButton.icon(
                                                    icon: const Icon(
                                                        Icons.check,
                                                        size: 20),
                                                    label:
                                                        const Text('Approve'),
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      backgroundColor:
                                                          const Color(
                                                              0xFF4CAF50),
                                                      foregroundColor:
                                                          Colors.white,
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(12),
                                                      ),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          vertical: 14),
                                                    ),
                                                    onPressed: () =>
                                                        _showPricingDialog(
                                                            context,
                                                            userId,
                                                            data),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            childCount: requests.length,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'N/A';

    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      return '${date.day}/${date.month}/${date.year}';
    }

    return 'N/A';
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: const Color(0xFF6C5B7B).withOpacity(0.8),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF6C5B7B).withOpacity(0.9),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.grey[800],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showApproveConfirmation(
      BuildContext context, String userId, Map<String, dynamic> data) {
    final fullName = data['fullName'] as String? ?? 'this guide';
    final pricing = _pricingData[userId] ?? {'hourlyRate': 500, 'minHours': 1};

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Confirm Approval',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _gradientColors.last,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Are you sure you want to approve $fullName?',
                style: TextStyle(color: Colors.grey[800]),
              ),
              const SizedBox(height: 16),
              Text(
                'Pricing Details:',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _gradientColors[2],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '- Hourly Rate: ₹${pricing['hourlyRate']}',
                style: TextStyle(color: Colors.grey[800]),
              ),
              Text(
                '- Minimum Hours: ${pricing['minHours']}',
                style: TextStyle(color: Colors.grey[800]),
              ),
              const SizedBox(height: 8),
              Text(
                'Availability will be set to "available" by default.',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: _gradientColors[1],
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _gradientColors.last,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _approveRequest(userId, data);
                    },
                    child: const Text(
                      'Approve',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRejectConfirmation(
      BuildContext context, String userId, String? email, String fullName) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Confirm Rejection',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _gradientColors[1],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Are you sure you want to reject $fullName\'s application?',
                style: TextStyle(color: Colors.grey[800]),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: _gradientColors[3],
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _gradientColors[1],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _rejectRequest(userId, email, fullName);
                    },
                    child: const Text(
                      'Reject',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
