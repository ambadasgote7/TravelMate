import 'package:flutter/material.dart';
import 'package:smart_local_guide/screens/completed_tours.dart';
import 'guide_registration_requests.dart';
import 'guide_list.dart';
import 'tourist_list.dart';
import 'tourist_request.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFFF8B195),
                Color(0xFFF67280),
                Color(0xFFC06C84),
                Color(0xFF6C5B7B),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(20),
            ),
          ),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(20),
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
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
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildDashboardCard(
                  context,
                  Icons.person_add,
                  'Guide Registration Requests',
                  [Color(0xFFF67280), Color(0xFFC06C84)],
                  () => _navigateTo(context, const GuideRegistrationRequests()),
                ),
                const SizedBox(height: 16),
                _buildDashboardCard(
                  context,
                  Icons.people,
                  'Guide List',
                  [Color(0xFF6C5B7B), Color(0xFF355C7D)],
                  () => _navigateTo(context, const GuideList()),
                ),
                const SizedBox(height: 16),
                _buildDashboardCard(
                  context,
                  Icons.travel_explore,
                  'Tourist List',
                  [Color(0xFFF8B195), Color(0xFFF67280)],
                  () => _navigateTo(context, const TouristList()),
                ),
                const SizedBox(height: 16),
                _buildDashboardCard(
                  context,
                  Icons.assignment,
                  'Tourist Requests',
                  [Color(0xFFC06C84), Color(0xFF6C5B7B)],
                  () => _navigateTo(context, const TouristRequestsPage()),
                ),
                const SizedBox(height: 16),
                _buildDashboardCard(
                  context,
                  Icons.tour,
                  'Complete Tours',
                  [Color(0xFF6C5B7B), Color(0xFF355C7D)],
                  () => _navigateTo(context, const CompletedToursPage()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateTo(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  Widget _buildDashboardCard(
    BuildContext context,
    IconData icon,
    String text,
    List<Color> gradientColors,
    VoidCallback onPressed,
  ) {
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: [
            BoxShadow(
              color: gradientColors.last.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onPressed,
          splashColor: Colors.white.withOpacity(0.2),
          highlightColor: Colors.white.withOpacity(0.1),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
            child: Row(
              children: [
                Icon(icon, size: 28, color: Colors.white),
                const SizedBox(width: 16),
                Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right, color: Colors.white70),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
