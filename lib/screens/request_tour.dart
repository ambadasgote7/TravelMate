import 'package:flutter/material.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

void main() {
  runApp(MaterialApp(
    title: 'Tour Guide App',
    theme: ThemeData(
      primarySwatch: Colors.deepPurple,
      colorScheme: ColorScheme.light(
        primary: Color(0xFF6C5B7B), // Deep purple
        secondary: Color(0xFFF67280), // Coral
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    ),
    home: RequestTourPage(
      location: 'Paris',
      languages: ['English', 'French'],
      duration: '2 hours',
    ),
  ));
}

class RequestTourPage extends StatefulWidget {
  final String location;
  final List<String> languages;
  final String duration;

  const RequestTourPage({
    Key? key,
    required this.location,
    required this.languages,
    required this.duration,
  }) : super(key: key);

  @override
  _RequestTourPageState createState() => _RequestTourPageState();
}

class _RequestTourPageState extends State<RequestTourPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<Map<String, dynamic>> _availableGuides = [];
  bool _isLoading = true;
  String _requestStatus = 'none';
  String _currentRequestId = '';
  String _tourPin = '';
  Map<String, dynamic>? _currentGuide;
  double? _hourlyRate;
  double? _totalCost;

  // Color scheme
  final Color _primaryColor = Color(0xFF6C5B7B); // Deep purple
  final Color _secondaryColor = Color(0xFFF67280); // Coral
  final Color _accentColor = Color(0xFFC06C84); // Warm purple
  final Color _backgroundColor = Color(0xFFF8B195); // Peach
  final Color _cardColor = Colors.white.withOpacity(0.9);
  final Color _textColor = Color(0xFF355C7D);

  @override
  void initState() {
    super.initState();
    _fetchVerifiedGuides();
    _checkExistingRequests();
  }

  Future<void> _fetchVerifiedGuides() async {
    setState(() => _isLoading = true);

    try {
      var guidesQuery = _firestore
          .collection('verified_guides')
          .where('tourLocations', arrayContains: widget.location)
          .where('availability', isEqualTo: 'available');

      var guidesSnapshot = await guidesQuery.get();

      _availableGuides = guidesSnapshot.docs.where((doc) {
        final guideData = doc.data();
        final languages = (guideData['languages'] as List)
            .map((lang) => lang['name'].toString().toLowerCase())
            .toList();
        final hourlyRate =
            (guideData['pricing']?['hourlyRate'] as num?)?.toDouble() ?? 0.0;
        final rating = (guideData['rating'] as num?)?.toDouble() ?? 0.0;

        return widget.languages.any((reqLang) => languages
            .any((guideLang) => guideLang.contains(reqLang.toLowerCase())));
      }).map((doc) {
        var guideData = doc.data();
        guideData['id'] = doc.id;
        return guideData;
      }).toList();

      _availableGuides
          .sort((a, b) => (b['rating'] ?? 0.0).compareTo(a['rating'] ?? 0.0));
    } catch (e) {
      print('Error fetching guides: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _checkExistingRequests() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        setState(() {
          _requestStatus = 'none';
          _isLoading = false;
        });
        return;
      }

      final query = await _firestore
          .collection('tour_requests')
          .where('touristId', isEqualTo: user.uid)
          .where('status',
              whereIn: ['pending', 'accepted', 'started', 'rejected'])
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final doc = query.docs.first;
        final status = doc['status'];

        if (status == 'rejected') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showRejectionDialogAndPop(doc);
          });
          return;
        }

        final guideDoc = await _firestore
            .collection('verified_guides')
            .doc(doc['guideId'])
            .get();

        final guideData = guideDoc.data();
        if (guideData != null) {
          final duration =
              int.tryParse(widget.duration.replaceAll(RegExp(r'[^0-9]'), '')) ??
                  1;
          final hourlyRate = guideData['pricing']?['hourlyRate'] ?? 0;
          final totalCost = hourlyRate * duration;

          setState(() {
            _requestStatus = doc['status'];
            _tourPin = doc['tourPin'] ?? '';
            _currentRequestId = doc.id;
            _currentGuide = guideData;
            _hourlyRate = hourlyRate.toDouble();
            _totalCost = totalCost.toDouble();
            _isLoading = false;
          });

          _listenForRequestRejection();
        } else {
          setState(() {
            _requestStatus = 'none';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _requestStatus = 'none';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error checking existing requests: $e');
      setState(() {
        _requestStatus = 'none';
        _isLoading = false;
      });
    }
  }

  void _listenForRequestRejection() {
    _firestore
        .collection('tour_requests')
        .doc(_currentRequestId)
        .snapshots()
        .listen((doc) {
      if (doc.exists && doc['status'] == 'rejected') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showRejectionDialogAndPop(doc);
        });
      }
    });
  }

  Future<void> _showRejectionDialogAndPop(DocumentSnapshot requestDoc) async {
    final rejectionReason =
        requestDoc['rejectionReason'] ?? 'No specific reason provided';

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(
          'Request Rejected',
          style: TextStyle(
              color: Colors.red.shade700, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Unfortunately, the guide has rejected your tour request.',
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 10),
            Text(
              'Reason: $rejectionReason',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: Text(
              'OK',
              style: TextStyle(
                color: _primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _requestGuide(Map<String, dynamic> guide) async {
    setState(() => _isLoading = true);

    final guideId = guide['id'];
    if (guideId == null) {
      print('Error: Guide ID is missing');
      setState(() => _isLoading = false);
      return;
    }

    final duration =
        int.tryParse(widget.duration.replaceAll(RegExp(r'[^0-9]'), '')) ?? 1;
    final hourlyRate = guide['pricing']?['hourlyRate'] ?? 0;
    final totalCost = hourlyRate * duration;

    String tourPin = (100000 + DateTime.now().millisecond % 900000).toString();

    try {
      final docRef = await _firestore.collection('tour_requests').add({
        'touristId': _auth.currentUser!.uid,
        'guideId': guideId,
        'location': widget.location,
        'languages': widget.languages,
        'duration': widget.duration,
        'status': 'pending',
        'tourPin': tourPin,
        'totalCost': totalCost,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('notifications').add({
        'userId': guideId,
        'type': 'tour_request',
        'title': 'New Tour Request',
        'message':
            'You have a new tour request from ${_auth.currentUser?.displayName ?? 'a tourist'}',
        'tourPin': tourPin,
        'requestId': docRef.id,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _currentGuide = guide;
        _requestStatus = 'pending';
        _tourPin = tourPin;
        _currentRequestId = docRef.id;
        _hourlyRate = hourlyRate.toDouble();
        _totalCost = totalCost.toDouble();
        _isLoading = false;
      });

      _listenForRequestUpdates();
    } catch (e) {
      setState(() => _isLoading = false);
      print('Error requesting guide: $e');
    }
  }

  void _listenForRequestUpdates() {
    _firestore
        .collection('tour_requests')
        .doc(_currentRequestId)
        .snapshots()
        .listen((doc) {
      if (doc.exists) {
        final status = doc['status'];
        setState(() {
          _requestStatus = status;
        });
      }
    });
  }

  Future<void> _cancelRequest() async {
    setState(() => _isLoading = true);
    try {
      await _firestore
          .collection('tour_requests')
          .doc(_currentRequestId)
          .update({
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (_currentGuide != null && _currentGuide!['id'] != null) {
        await _firestore
            .collection('verified_guides')
            .doc(_currentGuide!['id'])
            .update({
          'availability': 'available',
        });
      }

      await _firestore.collection('notifications').add({
        'userId': _currentGuide?['id'],
        'type': 'tour_cancellation',
        'title': 'Tour Request Cancelled',
        'message': 'Tour request has been cancelled',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _requestStatus = 'none';
        _currentGuide = null;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      print('Error cancelling request: $e');
    }
  }

  Future<void> _navigateToReviewPage() async {
    final user = _auth.currentUser;
    if (user == null || _currentGuide == null) return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReviewPage(
          guideId: _currentGuide!['id'],
          tourRequestId: _currentRequestId,
          touristId: user.uid,
          guideName: _currentGuide!['fullName'] ?? 'the guide',
          primaryColor: _primaryColor,
          secondaryColor: _secondaryColor,
        ),
      ),
    );

    if (result == true) {
      setState(() {
        _requestStatus = 'completed';
      });
    }
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.white),
          SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
              SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(
      String title, String subtitle, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.2),
          ),
          padding: EdgeInsets.all(12),
          child: Icon(icon, color: color, size: 40),
        ),
        SizedBox(height: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        SizedBox(height: 5),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }

  Widget _buildPriceDetailRow(String label, String value,
      {bool isTotal = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isTotal ? _primaryColor : Colors.grey.shade700,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: isTotal ? _primaryColor : Colors.black,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              fontSize: isTotal ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: Text('Available Guides'),
        backgroundColor: _primaryColor,
        actions: [
          if (_requestStatus == 'pending')
            IconButton(
              icon: Icon(Icons.refresh, color: Colors.white),
              onPressed: () => _checkExistingRequests(),
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _primaryColor))
          : _requestStatus != 'none'
              ? _buildRequestStatusView()
              : _buildGuideListView(),
    );
  }

  Widget _buildGuideListView() {
    return Column(
      children: [
        // Tour Details Card
        Container(
          margin: EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_accentColor, _primaryColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                spreadRadius: 2,
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.tour, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Tour Details',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                  ],
                ),
                SizedBox(height: 12),
                _buildDetailRow('Location', widget.location, Icons.location_on),
                _buildDetailRow(
                    'Languages', widget.languages.join(', '), Icons.language),
                _buildDetailRow('Duration', widget.duration, Icons.timer),
              ],
            ),
          ),
        ),

        // Guides List
        Expanded(
          child: _availableGuides.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off, size: 50, color: _textColor),
                      SizedBox(height: 16),
                      Text('No guides available for your selection',
                          style: TextStyle(color: _textColor, fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _availableGuides.length,
                  itemBuilder: (context, index) {
                    final guide = _availableGuides[index];
                    return Card(
                      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      elevation: 4,
                      color: _cardColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {},
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _primaryColor,
                                    width: 2,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 28,
                                  backgroundImage: guide['profilePicture']
                                              ?.isNotEmpty ==
                                          true
                                      ? NetworkImage(guide['profilePicture'])
                                      : null,
                                  child: Icon(Icons.person,
                                      color: _primaryColor.withOpacity(0.3)),
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(guide['fullName'] ?? 'Guide',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: _textColor)),
                                    SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(Icons.star,
                                            color: Colors.amber, size: 16),
                                        SizedBox(width: 4),
                                        Text(
                                            '${guide['rating']?.toStringAsFixed(1) ?? '0.0'}',
                                            style:
                                                TextStyle(color: _textColor)),
                                        SizedBox(width: 16),
                                        Icon(Icons.attach_money, size: 16),
                                        SizedBox(width: 4),
                                        Text(
                                            '₹${guide['pricing']?['hourlyRate']?.toStringAsFixed(0) ?? '0'}/hr',
                                            style:
                                                TextStyle(color: _textColor)),
                                      ],
                                    ),
                                    SizedBox(height: 4),
                                    if (guide['languages'] != null)
                                      Text(
                                        'Speaks: ${(guide['languages'] as List).take(2).map((l) => l['name']).join(', ')}',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: _textColor.withOpacity(0.7)),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  gradient: LinearGradient(
                                    colors: [
                                      _primaryColor,
                                      _accentColor,
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: ElevatedButton(
                                  onPressed: () => _requestGuide(guide),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                  ),
                                  child: const Text(
                                    'Request',
                                    style: TextStyle(
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              )
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRequestStatusView() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          // Guide Profile Section
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: [_accentColor, _primaryColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  spreadRadius: 2,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 3,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: _primaryColor.withOpacity(0.2),
                    backgroundImage:
                        _currentGuide?['profilePicture']?.isNotEmpty == true
                            ? NetworkImage(_currentGuide!['profilePicture'])
                            : null,
                    child: Icon(Icons.person, size: 50, color: Colors.white),
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  _currentGuide?['fullName'] ?? 'Guide',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
                SizedBox(height: 8),
                if (_currentGuide?['phoneNumber'] != null)
                  Text(
                    '📞 ${_currentGuide?['phoneNumber']}',
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
              ],
            ),
          ),

          SizedBox(height: 20),

          // Tour PIN Section
          Container(
            padding: EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                colors: [_secondaryColor, _accentColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  spreadRadius: 2,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  'YOUR TOUR PIN',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.5,
                  ),
                ),
                SizedBox(height: 10),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    _tourPin,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4,
                      color: _primaryColor,
                    ),
                  ),
                ),
                SizedBox(height: 10),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Share this PIN with your guide when you meet',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 20),

          // Status Information Section
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  spreadRadius: 2,
                  blurRadius: 8,
                  offset: Offset(0, 4),
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_requestStatus == 'pending') ...[
                  _buildStatusIndicator(
                    'Pending',
                    'Waiting for guide to accept your request',
                    Icons.access_time,
                    Colors.orange,
                  ),
                  SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _cancelRequest,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade400,
                      padding:
                          EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Cancel Request',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ] else if (_requestStatus == 'accepted') ...[
                  _buildStatusIndicator(
                    'Accepted',
                    'Guide has accepted your request!',
                    Icons.check_circle,
                    Colors.green,
                  ),
                  SizedBox(height: 20),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Meet your guide at the agreed location and share your tour PIN',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _textColor),
                    ),
                  ),
                  SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _cancelRequest,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade400,
                      padding:
                          EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Cancel Tour',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ] else if (_requestStatus == 'ongoing') ...[
                  _buildStatusIndicator(
                    'Tour Started',
                    'Your tour is in progress! Enjoy!',
                    Icons.directions_walk,
                    Colors.blue,
                  ),
                  SizedBox(height: 20),
                ] else if (_requestStatus == 'completed') ...[
                  _buildStatusIndicator(
                    'Tour Completed',
                    'Thank you for using our service!',
                    Icons.verified,
                    Colors.green,
                  ),
                  SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      gradient: LinearGradient(
                        colors: [
                          _primaryColor,
                          _accentColor,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: ElevatedButton(
                      onPressed: _navigateToReviewPage,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding:
                            EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'View Review',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ] else if (_requestStatus == 'rejected') ...[
                  _buildStatusIndicator(
                    'Request Rejected',
                    'The guide has declined your tour request',
                    Icons.cancel,
                    Colors.red,
                  ),
                  SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      gradient: LinearGradient(
                        colors: [
                          _primaryColor,
                          _accentColor,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding:
                            EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Back to Search',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 20),
          // Pricing Information
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  spreadRadius: 2,
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.attach_money, color: _primaryColor),
                    SizedBox(width: 8),
                    Text(
                      'Pricing Details',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _primaryColor,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                _buildPriceDetailRow('Hourly Rate',
                    '₹${_hourlyRate?.toStringAsFixed(2) ?? 'N/A'}'),
                _buildPriceDetailRow('Duration', widget.duration),
                Divider(color: _textColor.withOpacity(0.2)),
                _buildPriceDetailRow(
                    'Total Cost', '₹${_totalCost?.toStringAsFixed(2) ?? 'N/A'}',
                    isTotal: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ReviewPage extends StatefulWidget {
  final String guideId;
  final String tourRequestId;
  final String touristId;
  final String guideName;
  final Color primaryColor;
  final Color secondaryColor;

  const ReviewPage({
    Key? key,
    required this.guideId,
    required this.tourRequestId,
    required this.touristId,
    required this.guideName,
    required this.primaryColor,
    required this.secondaryColor,
  }) : super(key: key);

  @override
  _ReviewPageState createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  int _rating = 0;
  final TextEditingController _reviewController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isSubmitting = false;
  bool _reviewSubmitted = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Review ${widget.guideName}'),
        backgroundColor: widget.primaryColor,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFFF8B195).withOpacity(0.3),
              Color(0xFF6C5B7B).withOpacity(0.1),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      SizedBox(height: 20),
                      Text(
                        'How was your tour with ${widget.guideName}?',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF355C7D)),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 30),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          5,
                          (index) => IconButton(
                            icon: Icon(
                              index < _rating ? Icons.star : Icons.star_border,
                              color: index < _rating
                                  ? Colors.amber
                                  : Colors.grey.shade400,
                              size: 40,
                            ),
                            onPressed: () {
                              setState(() {
                                _rating = index + 1;
                              });
                            },
                          ),
                        ),
                      ),
                      SizedBox(height: 30),
                      Card(
                        elevation: 4,
                        color: Colors.white.withOpacity(0.9),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: TextField(
                            controller: _reviewController,
                            maxLines: 5,
                            decoration: InputDecoration(
                              hintText: 'Share your experience...',
                              border: InputBorder.none,
                              hintStyle: TextStyle(color: Colors.grey.shade400),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 16),
                      if (_reviewSubmitted)
                        Container(
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.green.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green.shade300),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Thank you for your review! Your feedback helps improve the experience for future tourists.',
                                  style:
                                      TextStyle(color: Colors.green.shade800),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16),
              Container(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting || _reviewSubmitted
                      ? null
                      : () => _submitReview(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.primaryColor,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    disabledBackgroundColor: Colors.grey.shade300,
                  ),
                  child: _isSubmitting
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _reviewSubmitted ? 'Submitted' : 'Submit Review',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitReview() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select a rating'),
          backgroundColor: Colors.red.shade400,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Add the review to the reviews collection
      await _firestore.collection('reviews').add({
        'guideId': widget.guideId,
        'touristId': widget.touristId,
        'tourRequestId': widget.tourRequestId,
        'rating': _rating,
        'review': _reviewController.text,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Update the tour request status
      await _firestore
          .collection('tour_requests')
          .doc(widget.tourRequestId)
          .update({
        'status': 'completed',
        'reviewSubmitted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Calculate and update the guide's average rating
      final reviewsSnapshot = await _firestore
          .collection('reviews')
          .where('guideId', isEqualTo: widget.guideId)
          .get();

      if (reviewsSnapshot.docs.isNotEmpty) {
        double totalRating = 0;
        reviewsSnapshot.docs.forEach((doc) {
          totalRating += (doc.data()['rating'] ?? 0) as num;
        });

        double averageRating = totalRating / reviewsSnapshot.docs.length;

        await _firestore
            .collection('verified_guides')
            .doc(widget.guideId)
            .update({
          'rating': averageRating,
          'reviewCount': reviewsSnapshot.docs.length,
        });
      }

      setState(() {
        _isSubmitting = false;
        _reviewSubmitted = true;
      });

      // Navigate back after a delay
      Future.delayed(Duration(seconds: 2), () {
        Navigator.pop(context, true);
      });
    } catch (e) {
      print('Error submitting review: $e');
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit review. Please try again.'),
          backgroundColor: Colors.red.shade400,
        ),
      );
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }
}
