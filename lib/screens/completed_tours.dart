import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class CompletedToursPage extends StatefulWidget {
  const CompletedToursPage({Key? key}) : super(key: key);

  @override
  _CompletedToursPageState createState() => _CompletedToursPageState();
}

class _CompletedToursPageState extends State<CompletedToursPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late Stream<QuerySnapshot> _toursStream;
  bool _isSearching = false;
  String _currentSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _toursStream = _firestore
        .collection('completed_tours')
        .orderBy('completedAt', descending: true)
        .snapshots();
  }

  void _applySearchFilter(String query) {
    if (_currentSearchQuery == query) return;

    _currentSearchQuery = query;
    _isSearching = query.isNotEmpty;

    setState(() {
      if (query.isEmpty) {
        _toursStream = _firestore
            .collection('completed_tours')
            .orderBy('completedAt', descending: true)
            .snapshots();
      } else {
        // Search in multiple fields directly
        _toursStream = _firestore
            .collection('completed_tours')
            .orderBy('completedAt', descending: true)
            .snapshots();
      }
    });
  }

  void _resetSearch() {
    _currentSearchQuery = '';
    _isSearching = false;
    setState(() {
      _toursStream = _firestore
          .collection('completed_tours')
          .orderBy('completedAt', descending: true)
          .snapshots();
    });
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
          ),
        ),
        child: Column(
          children: [
            AppBar(
              title: _isSearching
                  ? TextField(
                      autofocus: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Search tours...',
                        hintStyle: TextStyle(color: Colors.white70),
                        border: InputBorder.none,
                      ),
                      onChanged: _applySearchFilter,
                    )
                  : const Text(
                      'Completed Tours',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
              centerTitle: true,
              backgroundColor: Colors.transparent,
              elevation: 0,
              actions: [
                if (!_isSearching)
                  IconButton(
                    icon: const Icon(Icons.search, color: Colors.white),
                    onPressed: () {
                      setState(() {
                        _isSearching = true;
                      });
                    },
                  ),
                if (_isSearching)
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () {
                      _resetSearch();
                      setState(() {
                        _isSearching = false;
                      });
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.filter_alt, color: Colors.white),
                  onPressed: () => _showFilterDialog(),
                ),
              ],
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _toursStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(
                      child: Text(
                        'No data available',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  }

                  // Filter documents locally based on search query
                  final filteredDocs = _currentSearchQuery.isEmpty
                      ? snapshot.data!.docs
                      : snapshot.data!.docs.where((doc) {
                          final tour = doc.data() as Map<String, dynamic>;
                          return _matchesSearchQuery(tour, _currentSearchQuery);
                        }).toList();

                  if (filteredDocs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.tour,
                            size: 100,
                            color: Colors.white.withOpacity(0.7),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            _isSearching
                                ? 'No Tours Found for "$_currentSearchQuery"'
                                : 'No Tours Found',
                            style: const TextStyle(
                              fontSize: 20,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_isSearching)
                            TextButton(
                              onPressed: _resetSearch,
                              child: const Text(
                                'Reset Search',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredDocs.length,
                    itemBuilder: (context, index) {
                      var doc = filteredDocs[index];
                      var tour = doc.data() as Map<String, dynamic>;

                      return _buildTourCard(tour, doc.id);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _matchesSearchQuery(Map<String, dynamic> tour, String query) {
    final searchLower = query.toLowerCase();

    // Check various fields for matches
    return (tour['guideName']?.toString().toLowerCase().contains(searchLower) ??
            false) ||
        (tour['touristName']?.toString().toLowerCase().contains(searchLower) ??
            false) ||
        (tour['location']?.toString().toLowerCase().contains(searchLower) ??
            false) ||
        (tour['guideEmail']
                ?.toString()
                .toLowerCase()
                .contains(searchLower) ??
            false) ||
        (tour['touristEmail']?.toString().toLowerCase().contains(searchLower) ??
            false) ||
        (tour['guidePhone']?.toString().toLowerCase().contains(searchLower) ??
            false) ||
        (tour['touristPhone']?.toString().toLowerCase().contains(searchLower) ??
            false);
  }

  Widget _buildTourCard(Map<String, dynamic> tour, String docId) {
    return GestureDetector(
      onTap: () => _showTourDetails(tour),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: const Color(0xFAFAFAFA).withOpacity(0.85),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      tour['guideName'] ?? 'Guide Name',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6C5B7B),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '₹${tour['totalCost']?.toStringAsFixed(2) ?? '0'}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.person, color: Colors.purple, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tourist: ${tour['touristName'] ?? 'Unknown'}',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[800],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tour['location'] ?? 'Location Not Specified',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[800],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.access_time, color: Colors.blue, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '${tour['duration'] ?? '1'} hour${tour['duration'] != '1' ? 's' : ''}',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[800],
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.calendar_today,
                      color: Colors.orange, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    _formatDate(tour['completedAt']),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[800],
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

  void _showTourDetails(Map<String, dynamic> tour) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                spreadRadius: 5,
              ),
            ],
          ),
          padding: const EdgeInsets.all(20),
          margin: const EdgeInsets.only(top: 50),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 60,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Tour Details',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF6C5B7B),
                  ),
                ),
                const Divider(height: 30),
                _buildDetailSection('Tourist Information', [
                  _buildDetailRow('Name', tour['touristName']),
                  _buildDetailRow('Email', tour['touristEmail']),
                  _buildDetailRow('Phone', tour['touristPhone']),
                ]),
                const Divider(height: 30),
                _buildDetailSection('Guide Information', [
                  _buildDetailRow('Name', tour['guideName']),
                  _buildDetailRow('Email', tour['guideEmail']),
                  _buildDetailRow('Phone', tour['guidePhone']),
                ]),
                const Divider(height: 30),
                _buildDetailSection('Tour Details', [
                  _buildDetailRow('Location', tour['location']),
                  _buildDetailRow('Duration', '${tour['duration']} hours'),
                  _buildDetailRow('Languages',
                      (tour['languages'] as List<dynamic>?)?.join(', ')),
                  _buildDetailRow('Hourly Rate',
                      '₹${tour['hourlyRate']?.toStringAsFixed(2)}'),
                  _buildDetailRow('Total Cost',
                      '₹${tour['totalCost']?.toStringAsFixed(2)}'),
                ]),
                const Divider(height: 30),
                _buildDetailSection('Timestamps', [
                  _buildDetailRow(
                      'Requested', _formatDateTime(tour['createdAt'])),
                  _buildDetailRow(
                      'Started', _formatDateTime(tour['startedAt'])),
                  _buildDetailRow(
                      'Completed', _formatDateTime(tour['completedAt'])),
                ]),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF6C5B7B),
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value ?? 'Not specified',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    DateTime? startDate;
    DateTime? endDate;
    double? minPrice;
    double? maxPrice;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Filter Tours'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      title: const Text('Date Range'),
                      subtitle: Text(
                        startDate == null && endDate == null
                            ? 'Select dates'
                            : '${startDate != null ? DateFormat('MMM d, y').format(startDate!) : ''} '
                                '${endDate != null ? '- ${DateFormat('MMM d, y').format(endDate!)}' : ''}',
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final DateTimeRange? picked = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() {
                            startDate = picked.start;
                            endDate = picked.end;
                          });
                        }
                      },
                    ),
                    const Divider(),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Min Price (₹)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (value) {
                        minPrice = double.tryParse(value);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Max Price (₹)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (value) {
                        maxPrice = double.tryParse(value);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _resetSearch();
                  },
                  child: const Text('Reset'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _applyFilters(startDate, endDate, minPrice, maxPrice);
                  },
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _applyFilters(DateTime? startDate, DateTime? endDate, double? minPrice,
      double? maxPrice) {
    Query query = _firestore.collection('completed_tours');

    if (startDate != null) {
      query = query.where('completedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
    }
    if (endDate != null) {
      query = query.where('completedAt',
          isLessThanOrEqualTo:
              Timestamp.fromDate(endDate.add(const Duration(days: 1))));
    }
    if (minPrice != null) {
      query = query.where('totalCost', isGreaterThanOrEqualTo: minPrice);
    }
    if (maxPrice != null) {
      query = query.where('totalCost', isLessThanOrEqualTo: maxPrice);
    }

    setState(() {
      _toursStream = query.orderBy('completedAt', descending: true).snapshots();
      _isSearching = true;
    });
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return 'Date not available';
    return DateFormat('MMM d, y').format(timestamp.toDate());
  }

  String _formatDateTime(Timestamp? timestamp) {
    if (timestamp == null) return 'Date not available';
    return DateFormat('MMM d, y - hh:mm a').format(timestamp.toDate());
  }
}

class CompletedToursRoute extends MaterialPageRoute {
  CompletedToursRoute()
      : super(builder: (context) => const CompletedToursPage());
}
