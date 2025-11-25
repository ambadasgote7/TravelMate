import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class GuideList extends StatefulWidget {
  const GuideList({Key? key}) : super(key: key);

  @override
  State<GuideList> createState() => _GuideListState();
}

class _GuideListState extends State<GuideList> {
  bool _isProcessing = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF8B195),
              Color(0xFFF67280),
              Color(0xFFC06C84),
              Color(0xFF6C5B7B),
            ],
            stops: [0.1, 0.4, 0.7, 1.0],
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Text(
              'Verified Guides',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.search, color: Colors.white),
                onPressed: () => _showSearchDialog(context),
              ),
            ],
          ),
          body: _isProcessing
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.white))
              : StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('verified_guides')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                          child:
                              CircularProgressIndicator(color: Colors.white));
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.verified_user,
                                size: 60, color: Colors.white),
                            SizedBox(height: 16),
                            Text(
                              'No verified guides found',
                              style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      );
                    }

                    var guides = snapshot.data!.docs;

                    // Apply search filter if there's a query
                    if (_searchQuery.isNotEmpty) {
                      guides = guides.where((guide) {
                        final data = guide.data() as Map<String, dynamic>;
                        final name =
                            data['fullName']?.toString().toLowerCase() ?? '';
                        final email =
                            data['email']?.toString().toLowerCase() ?? '';
                        final languages = (data['languages'] as List?)
                                ?.map((l) => l is Map
                                    ? l['name']?.toString().toLowerCase()
                                    : l.toString().toLowerCase())
                                .toList() ??
                            [];
                        final categories = (data['tourCategories'] as List?)
                                ?.map((c) => c.toString().toLowerCase())
                                .toList() ??
                            [];

                        return name.contains(_searchQuery.toLowerCase()) ||
                            email.contains(_searchQuery.toLowerCase()) ||
                            languages.any((lang) =>
                                lang!.contains(_searchQuery.toLowerCase())) ||
                            categories.any((cat) =>
                                cat.contains(_searchQuery.toLowerCase()));
                      }).toList();
                    }

                    return ListView.builder(
                      itemCount: guides.length,
                      padding: const EdgeInsets.all(8),
                      itemBuilder: (context, index) {
                        final guide = guides[index];
                        final data = guide.data() as Map<String, dynamic>;
                        final userId = guide.id;

                        final fullName =
                            data['fullName'] as String? ?? 'No Name';
                        final email = data['email'] as String? ?? '';
                        final phone =
                            data['phoneNumber'] as String? ?? 'Not provided';
                        final status = data['status'] as String? ?? '';
                        final hourlyRate =
                            data['pricing']?['hourlyRate']?.toString() ?? '0';
                        final currency = data['pricing']?['currency'] ?? 'INR';

                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          color: const Color(0xFAFAFAFA).withOpacity(0.9),
                          child: ExpansionTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.green[100],
                              child: const Icon(Icons.verified,
                                  color: Colors.green),
                            ),
                            title: Text(
                              fullName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  email,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                Text(
                                  'Rate: $currency $hourlyRate/hr',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildDetailRow(
                                        Icons.phone, 'Phone', phone),
                                    _buildDetailRow(
                                        Icons.star, 'Status', status),
                                    _buildDetailRow(Icons.work, 'Experience',
                                        '${data['yearsOfExperience']?.toString() ?? '0'} years'),
                                    _buildDetailRow(
                                        Icons.location_city,
                                        'City',
                                        data['city']?.toString() ??
                                            'Not provided'),
                                    _buildDetailRow(
                                        Icons.flag,
                                        'Country',
                                        data['country']?.toString() ??
                                            'Not provided'),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'Languages:',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    _buildLanguageChips(data['languages']),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'Tour Categories:',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    _buildCategoryChips(data['tourCategories']),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        icon: const Icon(Icons.delete,
                                            color: Colors.red),
                                        label: const Text('Remove Guide',
                                            style:
                                                TextStyle(color: Colors.red)),
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(
                                              color: Colors.red),
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 12),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                        ),
                                        onPressed: () =>
                                            _showDeleteConfirmation(
                                                context, userId, fullName),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF6C5B7B)),
          const SizedBox(width: 12),
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildLanguageChips(dynamic languages) {
    if (languages == null || !(languages is List)) {
      return const Text('No languages specified',
          style: TextStyle(color: Colors.grey));
    }

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: (languages as List).map((lang) {
        final languageName = lang is Map
            ? lang['name']?.toString() ?? 'Unknown'
            : lang.toString();
        return Chip(
          label: Text(languageName),
          backgroundColor: Colors.lightBlue[50],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryChips(dynamic categories) {
    if (categories == null || !(categories is List)) {
      return const Text('No categories specified',
          style: TextStyle(color: Colors.grey));
    }

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: (categories as List).map((cat) {
        return Chip(
          label: Text(cat?.toString() ?? 'Unknown'),
          backgroundColor: Colors.lightGreen[50],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _showSearchDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Guides',
            style: TextStyle(color: Color(0xFF6C5B7B))),
        content: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search by name, email or specialization',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _searchController.clear();
              setState(() {
                _searchQuery = '';
              });
            },
            child: const Text('Reset'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C5B7B),
            ),
            onPressed: () {
              setState(() {
                _searchQuery = _searchController.text;
              });
              Navigator.pop(context);
            },
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteGuide(String userId) async {
    setState(() {
      _isProcessing = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('verified_guides')
          .doc(userId)
          .delete();

      await FirebaseFirestore.instance.collection('guides').doc(userId).update({
        'isVerified': false,
        'status': 'removed',
        'removedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Guide removed successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error removing guide: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _showDeleteConfirmation(
      BuildContext context, String userId, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Removal',
            style: TextStyle(color: Color(0xFF6C5B7B))),
        content:
            Text('Are you sure you want to remove $name from verified guides?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            onPressed: () {
              Navigator.pop(context);
              _deleteGuide(userId);
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}
