import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';

class GuideDashboard extends StatefulWidget {
  @override
  _GuideDashboardState createState() => _GuideDashboardState();
}

class _GuideDashboardState extends State<GuideDashboard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<QuerySnapshot>? _requestsSubscription;
  List<Map<String, dynamic>> _currentRequests = [];
  Map<String, Map<String, dynamic>> _currentTourists = {};
  bool _isLoading = true;
  final TextEditingController _pinController = TextEditingController();
  int _currentIndex = 0; // 0: Active, 1: Completed, 2: Profile
  List<Map<String, dynamic>> _completedTours = [];
  Map<String, dynamic>? _guideData;

  @override
  void initState() {
    super.initState();
    _initializeDashboard();
    _setupFirebaseMessaging();
  }

  Future<void> _initializeDashboard() async {
    final guideId = _auth.currentUser?.uid;
    if (guideId == null) return;

    setState(() => _isLoading = true);

    try {
      // Load guide data
      final guideDoc =
          await _firestore.collection('verified_guides').doc(guideId).get();
      if (guideDoc.exists) {
        _guideData = guideDoc.data();
      }

      // Check for existing active requests
      final activeRequestQuery = await _firestore
          .collection('tour_requests')
          .where('guideId', isEqualTo: guideId)
          .where('status', whereIn: ['pending', 'accepted', 'ongoing']).get();

      if (activeRequestQuery.docs.isNotEmpty) {
        await _handleRequestsUpdate(activeRequestQuery.docs);
      }

      // Set up real-time listener for new requests
      _setupRealTimeRequestListener(guideId);

      // Load completed tours
      await _loadCompletedTours();
    } catch (e) {
      print('Initialization error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadCompletedTours() async {
    if (!mounted) return;

    final guideId = _auth.currentUser?.uid;
    if (guideId == null) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    try {
      setState(() => _isLoading = true);

      // Use a simpler query that doesn't require composite index
      final completedTours = await _firestore
          .collection('completed_tours')
          .where('guideId', isEqualTo: guideId)
          .get();

      if (!mounted) return;

      setState(() {
        _completedTours = completedTours.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'touristName': data['touristName'] ?? 'Unknown Tourist',
            'location': data['location'] ?? 'Not specified',
            'languages': data['languages'] ?? [],
            'duration': data['duration'] ?? 'Not specified',
            'totalCost': data['totalCost'] ?? 0.0,
            'startedAt': data['startedAt'],
            'completedAt': data['completedAt'],
            'touristPhone': data['touristPhone'] ?? 'Not available',
            'touristEmail': data['touristEmail'] ?? 'Not available',
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading completed tours: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load completed tours')),
        );
      }
    }
  }

  void _setupRealTimeRequestListener(String guideId) {
    _requestsSubscription?.cancel();

    _requestsSubscription = _firestore
        .collection('tour_requests')
        .where('guideId', isEqualTo: guideId)
        .where('status', whereIn: ['pending', 'accepted', 'ongoing'])
        .snapshots()
        .listen((snapshot) async {
          if (snapshot.docs.isNotEmpty) {
            await _handleRequestsUpdate(snapshot.docs);
          } else {
            _clearCurrentRequests();
          }
        }, onError: (error) {
          print("Real-time request listener error: $error");
          _setLoading(false);
        });
  }

  Future<void> _setupFirebaseMessaging() async {
    try {
      NotificationSettings settings =
          await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        const AndroidInitializationSettings androidInitialize =
            AndroidInitializationSettings('app_icon');
        final InitializationSettings initializationSettings =
            InitializationSettings(android: androidInitialize);
        await _flutterLocalNotificationsPlugin
            .initialize(initializationSettings);

        FirebaseMessaging.onMessage.listen(_handleIncomingMessage);
        FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);
      }
    } catch (e) {
      print('Firebase Messaging initialization error: $e');
    }
  }

  void _handleIncomingMessage(RemoteMessage message) {
    if (message.data['type'] == 'new_tour_request') {
      _refreshRequests();
      _showLocalNotification(
          title: 'New Tour Request', body: 'You have a new tour request!');
    }
  }

  void _handleBackgroundMessage(RemoteMessage message) {
    if (message.data['type'] == 'new_tour_request') {
      _refreshRequests();
    }
  }

  Future<void> _showLocalNotification(
      {required String title, required String body}) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'tour_channel',
      'Tour Notifications',
      importance: Importance.max,
      priority: Priority.high,
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await _flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecond,
      title,
      body,
      platformChannelSpecifics,
    );
  }

  Future<void> _updateGuideToken(String token) async {
    final guideId = _auth.currentUser?.uid;
    if (guideId == null) return;

    try {
      await _firestore.collection('users').doc(guideId).update({
        'fcmToken': token,
      });
    } catch (e) {
      print('Error updating guide token: $e');
    }
  }

  Future<void> _handleRequestsUpdate(
      List<QueryDocumentSnapshot> requestDocs) async {
    try {
      final newRequests = <Map<String, dynamic>>[];
      final newTourists = <String, Map<String, dynamic>>{};

      for (final requestDoc in requestDocs) {
        final requestData = requestDoc.data() as Map<String, dynamic>;
        final touristId = requestData['touristId'];

        if (touristId != null) {
          final touristDoc =
              await _firestore.collection('users').doc(touristId).get();
          if (touristDoc.exists) {
            newTourists[touristId] = touristDoc.data() as Map<String, dynamic>;
          }
        }

        newRequests.add({
          ...requestData,
          'id': requestDoc.id,
        });
      }

      if (mounted) {
        setState(() {
          _currentRequests = newRequests;
          _currentTourists = newTourists;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Error handling request update: $e");
      _setLoading(false);
    }
  }

  void _clearCurrentRequests() {
    if (mounted) {
      setState(() {
        _currentRequests.clear();
        _currentTourists.clear();
        _isLoading = false;
      });
    }
  }

  void _setLoading(bool loading) {
    if (mounted) setState(() => _isLoading = loading);
  }

  Future<void> _refreshRequests() async {
    final guideId = _auth.currentUser?.uid;
    if (guideId == null) return;

    try {
      final activeRequests = await _firestore
          .collection('tour_requests')
          .where('guideId', isEqualTo: guideId)
          .where('status', whereIn: ['pending', 'accepted', 'ongoing']).get();

      if (activeRequests.docs.isNotEmpty) {
        await _handleRequestsUpdate(activeRequests.docs);
      } else {
        _clearCurrentRequests();
      }
    } catch (e) {
      print('Error refreshing requests: $e');
    }
  }

  Future<void> _acceptRequest(String requestId) async {
    if (_auth.currentUser?.uid == null) return;
    _setLoading(true);

    try {
      await _firestore
          .collection('verified_guides')
          .doc(_auth.currentUser?.uid)
          .update({
        'availability': 'unavailable',
      });

      await _updateRequestStatus(requestId, 'accepted');

      final request = _currentRequests.firstWhere((r) => r['id'] == requestId);
      await _sendNotification(request['touristId'], 'request_accepted',
          'Request Accepted', 'Your tour request has been accepted');
    } catch (e) {
      print('Error accepting request: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to accept request')));
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _rejectRequest(String requestId) async {
    _setLoading(true);

    try {
      // Firestore transaction for atomic update
      await _firestore.runTransaction((transaction) async {
        final requestRef =
            _firestore.collection('tour_requests').doc(requestId);

        // Update request status
        transaction.update(requestRef, {
          'status': 'rejected',
          'rejectedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Update guide availability if no other accepted/ongoing requests
        final hasOtherActiveRequests = _currentRequests.any((r) =>
            r['id'] != requestId &&
            (r['status'] == 'accepted' || r['status'] == 'ongoing'));

        if (!hasOtherActiveRequests) {
          final guideRef = _firestore
              .collection('verified_guides')
              .doc(_auth.currentUser!.uid);
          transaction.update(guideRef, {'availability': 'available'});
        }
      });

      // Send notification to tourist
      final request = _currentRequests.firstWhere((r) => r['id'] == requestId);
      await _sendNotification(
          request['touristId'],
          'request_rejected',
          'Tour Request Rejected',
          'Your tour request has been rejected by the guide.');

      // Remove from current requests
      setState(() {
        _currentRequests.removeWhere((r) => r['id'] == requestId);
        if (_currentTourists.containsKey(request['touristId']) &&
            !_currentRequests
                .any((r) => r['touristId'] == request['touristId'])) {
          _currentTourists.remove(request['touristId']);
        }
      });

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Request successfully rejected'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e, stackTrace) {
      print('Detailed rejection error: $e\n$stackTrace');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to reject request: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _resetGuideAvailability() async {
    if (_auth.currentUser?.uid == null) return;

    try {
      await _firestore
          .collection('verified_guides')
          .doc(_auth.currentUser?.uid)
          .update({
        'availability': 'available',
      });
    } catch (e) {
      print('Error resetting guide availability: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update availability')),
      );
    }
  }

  Future<void> _verifyPinAndStartTour(String requestId) async {
    final pin = _pinController.text.trim();
    if (pin.isEmpty) return;
    _setLoading(true);

    try {
      final request = _currentRequests.firstWhere((r) => r['id'] == requestId);
      if (request['tourPin'] == pin) {
        await _updateRequestStatus(requestId, 'ongoing');
        _pinController.clear();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Invalid PIN. Please try again.')));
      }
    } catch (e) {
      print('Error verifying PIN: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('PIN verification failed')));
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _completeTourWithConfirmation(String requestId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Complete Tour'),
        content: Text('Are you sure you want to mark this tour as completed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Complete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _completeTour(requestId);
    }
  }

  Future<void> _completeTour(String requestId) async {
    if (!mounted) return;

    final request = _currentRequests.firstWhere((r) => r['id'] == requestId);
    final touristId = request['touristId'];
    final tourist = _currentTourists[touristId];

    // Validate all required data exists
    if (request == null ||
        tourist == null ||
        _guideData == null ||
        _auth.currentUser == null) {
      _showErrorSnackBar('Required data is missing');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Safely extract duration
      final durationString = request['duration'] ?? '1 hour';
      final durationHours =
          int.tryParse(durationString.replaceAll(RegExp(r'[^0-9]'), '')) ?? 1;

      // Safely extract pricing
      final pricing = _guideData!['pricing'] as Map<String, dynamic>? ?? {};
      final hourlyRate = (pricing['hourlyRate'] as num?)?.toDouble() ?? 0.0;

      final totalCost = hourlyRate * durationHours;

      final completedTourData = {
        'guideId': _auth.currentUser!.uid,
        'touristId': request['touristId'] ?? 'unknown',
        'touristName': tourist['name'] ?? 'Unknown Tourist',
        'touristPhone': tourist['mobile'] ?? 'Not provided',
        'touristEmail': tourist['email'] ?? 'Not provided',
        'guideName': _guideData!['fullName'] ?? 'Unknown Guide',
        'guidePhone': _guideData!['phoneNumber'] ?? 'Not provided',
        'guideEmail': _guideData!['email'] ?? 'Not provided',
        'location': request['location'] ?? 'Not specified',
        'languages': request['languages'] ?? [],
        'duration': durationString,
        'totalCost': totalCost,
        'completedAt': FieldValue.serverTimestamp(),
        'startedAt': request['startedAt'] ?? FieldValue.serverTimestamp(),
        'status': 'completed',
        'requestDetails': {
          'originalRequestId': request['id'] ?? 'unknown',
          'requestCreatedAt': request['createdAt'],
        },
        'paymentDetails': {
          'hourlyRate': hourlyRate,
          'durationHours': durationHours,
          'calculationMethod': 'hourly',
        }
      };

      final batch = _firestore.batch();
      final completedTourRef = _firestore.collection('completed_tours').doc();
      batch.set(completedTourRef, completedTourData);

      final requestRef =
          _firestore.collection('tour_requests').doc(request['id']);
      batch.update(requestRef, {
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'totalCost': totalCost,
        'completedTourDocId': completedTourRef.id,
      });

      // Update guide availability only if no other ongoing tours
      final hasOtherOngoingTours = _currentRequests
          .any((r) => r['id'] != requestId && r['status'] == 'ongoing');

      if (!hasOtherOngoingTours) {
        final guideRef = _firestore
            .collection('verified_guides')
            .doc(_auth.currentUser!.uid);
        batch.update(guideRef, {
          'availability': 'available',
          'lastTourCompleted': FieldValue.serverTimestamp(),
          'totalToursCompleted': FieldValue.increment(1),
          'totalEarnings': FieldValue.increment(totalCost),
        });
      } else {
        final guideRef = _firestore
            .collection('verified_guides')
            .doc(_auth.currentUser!.uid);
        batch.update(guideRef, {
          'lastTourCompleted': FieldValue.serverTimestamp(),
          'totalToursCompleted': FieldValue.increment(1),
          'totalEarnings': FieldValue.increment(totalCost),
        });
      }

      await batch.commit();

      if (mounted) {
        setState(() {
          _currentRequests.removeWhere((r) => r['id'] == requestId);
          if (!_currentRequests.any((r) => r['touristId'] == touristId)) {
            _currentTourists.remove(touristId);
          }
        });
        await _loadCompletedTours();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tour completed successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, stackTrace) {
      print('Error completing tour: $e\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to complete tour. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  dynamic _validateField(
      Map<String, dynamic> data, String key, dynamic defaultValue) {
    if (data.containsKey(key) && data[key] != null) {
      return data[key];
    }
    print(
        'Warning: Field $key is missing or null. Using default value: $defaultValue');
    return defaultValue;
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 5),
      ),
    );
  }

  Future<void> _updateRequestStatus(String requestId, String status) async {
    await _firestore.collection('tour_requests').doc(requestId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _sendNotification(
      String userId, String type, String title, String message) async {
    await _firestore.collection('notifications').add({
      'userId': userId,
      'type': type,
      'title': title,
      'message': message,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _logout() async {
    try {
      await _auth.signOut();
      Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
    } catch (e) {
      print('Error during logout: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to logout. Please try again.')),
      );
    }
  }

  @override
  void dispose() {
    _requestsSubscription?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 600;

    if (_isLoading) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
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
          child: Center(
              child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white))),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Guide Dashboard', style: TextStyle(color: Colors.white)),
        backgroundColor: Color(0xFF6C5B7B).withOpacity(0.8),
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
        actions: [
          if (_currentIndex == 0 && _currentRequests.isNotEmpty)
            IconButton(
              icon: Icon(Icons.refresh, color: Colors.white),
              onPressed: _refreshRequests,
            ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) {
              if (value == 'logout') {
                _logout();
              }
            },
            itemBuilder: (BuildContext context) {
              return [
                PopupMenuItem<String>(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, color: Color(0xFF6C5B7B)),
                      SizedBox(width: 8),
                      Text('Logout'),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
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
        child: _getCurrentScreen(isDesktop),
      ),
      bottomNavigationBar: isDesktop
          ? null
          : Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                color: Color(0xFF6C5B7B).withOpacity(0.8),
              ),
              child: BottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                backgroundColor: Colors.transparent,
                selectedItemColor: Colors.white,
                unselectedItemColor: Colors.white.withOpacity(0.6),
                elevation: 0,
                items: [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.tour),
                    label: 'Active Tour',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.history),
                    label: 'Completed Tours',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.person),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
    );
  }

  Widget _getCurrentScreen(bool isDesktop) {
    if (isDesktop) {
      return Row(
        children: [
          NavigationRail(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            labelType: NavigationRailLabelType.all,
            backgroundColor: Color(0xFF6C5B7B).withOpacity(0.8),
            selectedIconTheme: IconThemeData(color: Colors.white),
            unselectedIconTheme:
                IconThemeData(color: Colors.white.withOpacity(0.6)),
            selectedLabelTextStyle: TextStyle(color: Colors.white),
            unselectedLabelTextStyle:
                TextStyle(color: Colors.white.withOpacity(0.6)),
            destinations: [
              NavigationRailDestination(
                icon: Icon(Icons.tour),
                label: Text('Active'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.history),
                label: Text('Completed'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.person),
                label: Text('Profile'),
              ),
            ],
          ),
          VerticalDivider(thickness: 1, width: 1),
          Expanded(child: _buildCurrentContent()),
        ],
      );
    } else {
      return _buildCurrentContent();
    }
  }

  Widget _buildCurrentContent() {
    switch (_currentIndex) {
      case 0:
        return _buildActiveTourView();
      case 1:
        return _buildCompletedToursView();
      case 2:
        return _buildProfileView();
      default:
        return _buildActiveTourView();
    }
  }

  Widget _buildActiveTourView() {
    if (_currentRequests.isEmpty) {
      return _buildNoRequestsView();
    }

    // Group requests by status
    final pendingRequests =
        _currentRequests.where((r) => r['status'] == 'pending').toList();
    final acceptedRequests =
        _currentRequests.where((r) => r['status'] == 'accepted').toList();
    final ongoingRequests =
        _currentRequests.where((r) => r['status'] == 'ongoing').toList();

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ongoingRequests.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Ongoing Tours',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            ...ongoingRequests
                .map((request) => _buildOngoingTourCard(request))
                .toList(),
            SizedBox(height: 20),
          ],
          if (acceptedRequests.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Accepted Requests',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            ...acceptedRequests
                .map((request) => _buildVerifyPinCard(request))
                .toList(),
            SizedBox(height: 20),
          ],
          if (pendingRequests.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Pending Requests',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            ...pendingRequests
                .map((request) => _buildPendingRequestCard(request))
                .toList(),
          ],
        ],
      ),
    );
  }

  Widget _buildNoRequestsView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search, size: 60, color: Colors.white),
          SizedBox(height: 20),
          Text('No active tour requests',
              style: TextStyle(fontSize: 18, color: Colors.white)),
          SizedBox(height: 10),
          Text('Requests will appear here automatically',
              style: TextStyle(color: Colors.white.withOpacity(0.8))),
        ],
      ),
    );
  }

  Widget _buildPendingRequestCard(Map<String, dynamic> request) {
    final tourist = _currentTourists[request['touristId']] ?? {};
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      color: Colors.white.withOpacity(0.9),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'New Tour Request',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF6C5B7B),
              ),
            ),
            SizedBox(height: 12),
            _buildDetailCard(
              icon: Icons.person,
              title: 'Tourist',
              value: tourist['name'] ?? 'Unknown',
            ),
            _buildDetailCard(
              icon: Icons.location_on,
              title: 'Location',
              value: request['location'] ?? 'Not specified',
            ),
            _buildDetailCard(
              icon: Icons.language,
              title: 'Languages',
              value: (request['languages'] as List?)?.join(', ') ?? '',
            ),
            _buildDetailCard(
              icon: Icons.timer,
              title: 'Duration',
              value: request['duration'] ?? 'Not specified',
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildActionButton(
                  'Accept',
                  Color(0xFF6C5B7B),
                  () => _acceptRequest(request['id']),
                  icon: Icons.check,
                ),
                _buildActionButton(
                  'Reject',
                  Color(0xFFF67280),
                  () => _rejectRequest(request['id']),
                  icon: Icons.close,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerifyPinCard(Map<String, dynamic> request) {
    final tourist = _currentTourists[request['touristId']] ?? {};
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      color: Colors.white.withOpacity(0.9),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Verify Tour PIN',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF6C5B7B),
              ),
            ),
            SizedBox(height: 12),
            _buildDetailCard(
              icon: Icons.person,
              title: 'Tourist',
              value: tourist['name'] ?? 'Unknown',
            ),
            _buildDetailCard(
              icon: Icons.phone,
              title: 'Phone',
              value: tourist['mobile'] ?? 'Not available',
            ),
            _buildDetailCard(
              icon: Icons.email,
              title: 'Email',
              value: tourist['email'] ?? 'Not available',
            ),
            _buildDetailCard(
              icon: Icons.location_on,
              title: 'Location',
              value: request['location'] ?? 'Not specified',
            ),
            _buildDetailCard(
              icon: Icons.language,
              title: 'Languages',
              value: (request['languages'] as List?)?.join(', ') ?? '',
            ),
            _buildDetailCard(
              icon: Icons.timer,
              title: 'Duration',
              value: request['duration'] ?? 'Not specified',
            ),
            SizedBox(height: 12),
            TextField(
              controller: _pinController,
              decoration: InputDecoration(
                labelText: 'Enter Tour PIN',
                labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Color(0xFF6C5B7B)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Color(0xFF6C5B7B)),
                ),
                prefixIcon: Icon(Icons.lock, color: Color(0xFF6C5B7B)),
              ),
              keyboardType: TextInputType.number,
              style: TextStyle(color: Colors.black),
            ),
            SizedBox(height: 16),
            Center(
              child: ElevatedButton.icon(
                onPressed: () => _verifyPinAndStartTour(request['id']),
                icon: Icon(Icons.directions_walk, color: Colors.white),
                label:
                    Text('START TOUR', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF6C5B7B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOngoingTourCard(Map<String, dynamic> request) {
    final tourist = _currentTourists[request['touristId']] ?? {};
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      color: Colors.white.withOpacity(0.9),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.directions_walk, size: 40, color: Color(0xFF6C5B7B)),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tour in Progress',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF6C5B7B),
                        ),
                      ),
                      Text(
                        'With ${tourist['name'] ?? 'the tourist'}',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            _buildTouristContactInfo(tourist),
            SizedBox(height: 16),
            _buildTourDetailItem(
              icon: Icons.location_on,
              title: 'Location',
              value: request['location'] ?? 'Not specified',
            ),
            _buildTourDetailItem(
              icon: Icons.timer,
              title: 'Duration',
              value: request['duration'] ?? 'Not specified',
            ),
            SizedBox(height: 16),
            Center(
              child: ElevatedButton.icon(
                onPressed: () => _completeTourWithConfirmation(request['id']),
                icon: Icon(Icons.check_circle, color: Colors.white),
                label: Text('COMPLETE TOUR',
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF6C5B7B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTouristContactInfo(Map<String, dynamic> tourist) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      color: Colors.white.withOpacity(0.8),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              'Tourist Contact',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF6C5B7B),
              ),
            ),
            SizedBox(height: 8),
            _buildContactTile(
              Icons.phone,
              'Phone',
              tourist['mobile'] ?? 'Not available',
            ),
            if (tourist['email'] != null)
              _buildContactTile(
                Icons.email,
                'Email',
                tourist['email'] ?? 'Not available',
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedToursView() {
    if (_completedTours.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 60, color: Colors.white),
            SizedBox(height: 20),
            Text('No completed tours yet',
                style: TextStyle(fontSize: 18, color: Colors.white)),
            SizedBox(height: 10),
            Text('Your completed tours will appear here',
                style: TextStyle(color: Colors.white.withOpacity(0.8))),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: _completedTours.length,
      itemBuilder: (context, index) {
        final tour = _completedTours[index];
        final startDate = tour['startedAt']?.toDate();
        final endDate = tour['completedAt']?.toDate();
        final totalCost = (tour['totalCost'] as num?)?.toDouble() ?? 0.0;

        return Card(
          margin: EdgeInsets.only(bottom: 16),
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          color: Colors.white.withOpacity(0.9),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Tour with ${tour['touristName']}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF6C5B7B),
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        '₹${totalCost.toStringAsFixed(2)}',
                        style: TextStyle(color: Colors.white),
                      ),
                      backgroundColor: Color(0xFFC06C84),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                _buildTourDetailItem(
                  icon: Icons.location_on,
                  title: 'Location',
                  value: tour['location'] ?? 'Not specified',
                ),
                _buildTourDetailItem(
                  icon: Icons.timer,
                  title: 'Duration',
                  value: tour['duration'] ?? 'Not specified',
                ),
                _buildTourDetailItem(
                  icon: Icons.language,
                  title: 'Languages',
                  value: (tour['languages'] as List?)?.join(', ') ?? '',
                ),
                if (startDate != null)
                  _buildTourDetailItem(
                    icon: Icons.play_arrow,
                    title: 'Started',
                    value:
                        DateFormat('MMM dd, yyyy - hh:mm a').format(startDate),
                  ),
                if (endDate != null)
                  _buildTourDetailItem(
                    icon: Icons.check,
                    title: 'Completed',
                    value: DateFormat('MMM dd, yyyy - hh:mm a').format(endDate),
                  ),
                SizedBox(height: 12),
                Divider(color: Color(0xFF6C5B7B).withOpacity(0.2)),
                SizedBox(height: 8),
                Text(
                  'Tourist Contact',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF6C5B7B),
                  ),
                ),
                SizedBox(height: 8),
                _buildTourDetailItem(
                  icon: Icons.phone,
                  title: 'Phone',
                  value: tour['touristPhone'] ?? 'Not available',
                ),
                _buildTourDetailItem(
                  icon: Icons.email,
                  title: 'Email',
                  value: tour['touristEmail'] ?? 'Not available',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileView() {
    if (_guideData == null) {
      return Center(
        child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          CircleAvatar(
            radius: 60,
            backgroundColor: Colors.white.withOpacity(0.3),
            child: Icon(
              Icons.person,
              size: 60,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 20),
          Text(
            _guideData!['fullName'] ?? 'Guide',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 5),
          Text(
            _guideData!['email'] ?? 'No email',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          SizedBox(height: 30),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 600),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              color: Colors.white.withOpacity(0.9),
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildProfileDetailItem(
                      icon: Icons.phone,
                      title: 'Phone',
                      value: _guideData!['phoneNumber'] ?? 'Not provided',
                    ),
                    Divider(color: Color(0xFF6C5B7B).withOpacity(0.2)),
                    _buildProfileDetailItem(
                      icon: Icons.language,
                      title: 'Primary Language',
                      value: _guideData!['primaryLanguage'] ?? 'Not specified',
                    ),
                    Divider(color: Color(0xFF6C5B7B).withOpacity(0.2)),
                    _buildProfileDetailItem(
                      icon: Icons.star,
                      title: 'Rating',
                      value:
                          (_guideData!['rating']?.toStringAsFixed(1) ?? '0.0'),
                    ),
                    Divider(color: Color(0xFF6C5B7B).withOpacity(0.2)),
                    _buildProfileDetailItem(
                      icon: Icons.tour,
                      title: 'Tours Completed',
                      value: (_guideData!['totalToursCompleted']?.toString() ??
                          '0'),
                    ),
                    Divider(color: Color(0xFF6C5B7B).withOpacity(0.2)),
                    _buildProfileDetailItem(
                      icon: Icons.attach_money,
                      title: 'Total Earnings',
                      value:
                          '₹${(_guideData!['totalEarnings']?.toStringAsFixed(2) ?? '0.00')}',
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: 30),
          ElevatedButton(
            onPressed: _logout,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
              child: Text('LOGOUT', style: TextStyle(color: Colors.white)),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFF67280),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      color: Colors.white.withOpacity(0.8),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: Color(0xFF6C5B7B)),
            SizedBox(width: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF6C5B7B),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(String text, Color color, VoidCallback onPressed,
      {IconData? icon}) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon ?? Icons.help, color: Colors.white),
      label: Text(text, style: TextStyle(color: Colors.white)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
      ),
    );
  }

  Widget _buildContactTile(IconData icon, String title, String subtitle) {
    return ListTile(
      leading: Icon(icon, color: Color(0xFF6C5B7B)),
      title: Text(title, style: TextStyle(color: Color(0xFF6C5B7B))),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 16, color: Colors.black87),
      ),
    );
  }

  Widget _buildTourDetailItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Color(0xFF6C5B7B)),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF6C5B7B),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileDetailItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Color(0xFF6C5B7B)),
          SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF6C5B7B),
                ),
              ),
              SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
