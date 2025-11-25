import 'package:flutter/material.dart';
import 'package:smart_local_guide/screens/login_screen.dart';
import 'package:smart_local_guide/screens/tourist_dashboard.dart';
import 'package:smart_local_guide/screens/services_page.dart';
import 'package:smart_local_guide/screens/contact_page.dart';

class AboutUsPage extends StatefulWidget {
  final UserModel user;

  AboutUsPage({required this.user});

  @override
  _AboutUsPageState createState() => _AboutUsPageState();
}

class _AboutUsPageState extends State<AboutUsPage> {
  // App color scheme
  final Color peach = Color(0xFFF8B195);
  final Color coral = Color(0xFFF67280);
  final Color warmPurple = Color(0xFFC06C84);
  final Color deepPurple = Color(0xFF6C5B7B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [peach, coral, warmPurple, deepPurple],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Text(
          "About Us",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [peach.withOpacity(0.3), coral.withOpacity(0.2)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      coral.withOpacity(0.8),
                      warmPurple.withOpacity(0.8)
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Our Story",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "Connecting travelers with authentic local experiences since 2022",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 25),

              // Our Mission
              _buildInfoSection(
                "Our Mission",
                "Empowering travelers to experience destinations like a local while providing income opportunities for knowledgeable locals.",
                Icons.public,
              ),

              // Company History
              _buildInfoSection(
                "Company History",
                "Founded in 2022 by a group of travel enthusiasts who believed in the power of authentic local connections. What started as a small network of guides in three cities has grown into a global community connecting thousands of travelers with local experts.",
                Icons.history,
              ),

              // Team Section
              SizedBox(height: 25),
              Text(
                "Our Team",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: deepPurple,
                ),
              ),
              SizedBox(height: 15),

              // Team Members Grid
              LayoutBuilder(
                builder: (context, constraints) {
                  // Determine grid layout based on screen width
                  final screenWidth = MediaQuery.of(context).size.width;
                  final crossAxisCount = screenWidth > 600 ? 2 : 1;
                  final childAspectRatio = screenWidth > 600 ? 0.85 : 1.2;

                  return GridView.count(
                    crossAxisCount: crossAxisCount,
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 15,
                    crossAxisSpacing: 15,
                    childAspectRatio: childAspectRatio,
                    children: [
                      _buildTeamMember(
                          "Ambadas Gote",
                          "CEO & Founder",
                          "assets/images/ag1.jpg", // Updated path
                          "Former travel blogger with 10+ years of experience in tourism"),
                      _buildTeamMember(
                          "Akshay Ingale",
                          "CTO",
                          "assets/images/akshay.jpg", // Updated path
                          "Tech entrepreneur with expertise in mobile applications"),
                      _buildTeamMember(
                          "Nurandayya Hiremath",
                          "Head of Operations",
                          "assets/images/ritesh.jpg", // Updated path
                          "15 years in hospitality and tourism management"),
                      _buildTeamMember(
                          "Devidas Kakade",
                          "Community Manager",
                          "assets/images/sunny.jpg", // Updated path
                          "Expert in building and nurturing online communities"),
                    ],
                  );
                },
              ),

              // Values Section
              SizedBox(height: 25),
              Text(
                "Our Values",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: deepPurple,
                ),
              ),
              SizedBox(height: 15),

              _buildValueCard(
                  "Authenticity",
                  "We believe in real connections and genuine experiences that stay with you long after your journey ends.",
                  Icons.verified),

              _buildValueCard(
                  "Community",
                  "We foster a global community of travelers and locals who share knowledge, stories, and cultures.",
                  Icons.people),

              _buildValueCard(
                  "Sustainability",
                  "We promote responsible tourism that benefits local economies and preserves cultural heritage.",
                  Icons.eco),

              _buildValueCard(
                  "Innovation",
                  "We continuously improve our platform to make connecting with locals seamless and rewarding.",
                  Icons.lightbulb),

              // Achievements
              SizedBox(height: 25),
              Text(
                "Our Achievements",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: deepPurple,
                ),
              ),
              SizedBox(height: 15),

              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAchievement(
                        "2024", "Expanded to 50+ countries worldwide"),
                    _buildAchievement("2023",
                        "Named 'Best Travel App' by Travel & Leisure Magazine"),
                    _buildAchievement(
                        "2023", "Reached 1 million app downloads"),
                    _buildAchievement(
                        "2022", "Secured Series A funding of \$5 million"),
                    _buildAchievement(
                        "2022", "Launched in our first 10 cities"),
                  ],
                ),
              ),

              // Testimonials
              SizedBox(height: 25),
              Text(
                "What People Say About Us",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: deepPurple,
                ),
              ),
              SizedBox(height: 15),

              _buildTestimonialCard(
                  "The local guide we met through this app made our trip to Kyoto unforgettable. She showed us hidden gems we would never have found on our own!",
                  "Jessica T.",
                  "San Francisco, USA",
                  4.8),

              _buildTestimonialCard(
                  "As a local guide, this platform has allowed me to share my passion for my city while earning extra income. The connections I've made with travelers from around the world are priceless.",
                  "Marco L.",
                  "Florence, Italy",
                  5.0),

              SizedBox(height: 30),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [peach, coral, warmPurple, deepPurple],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(Icons.home, "Home", 0),
              _buildNavItem(Icons.travel_explore, "Services", 1),
              _buildNavItem(Icons.info, "About Us", 2, isSelected: true),
              _buildNavItem(Icons.contact_mail, "Contact", 3),
              _buildNavItem(Icons.logout, "Logout", 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index,
      {bool isSelected = false}) {
    return InkWell(
      onTap: () {
        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) => TouristDashboard(user: widget.user)),
          );
        } else if (index == 1) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) => ServicesPage(user: widget.user)),
          );
        } else if (index == 3) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) => ContactPage(user: widget.user)),
          );
        } else if (index == 4) {
          _showLogoutConfirmation(context);
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? Colors.white : Colors.white.withOpacity(0.7),
            size: isSelected ? 28 : 24,
          ),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white.withOpacity(0.7),
              fontSize: isSelected ? 12 : 10,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(String title, String description, IconData icon) {
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      margin: EdgeInsets.only(bottom: 20),
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [coral, warmPurple],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                SizedBox(width: 15),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: deepPurple,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 15),
            Divider(color: peach.withOpacity(0.5)),
            SizedBox(height: 10),
            Text(
              description,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[800],
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamMember(
      String name, String role, String imagePath, String bio) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Image container for the face
          Expanded(
            flex: 3, // Allocate more space for the image
            child: Container(
              width: double.infinity,
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
                child: Image.asset(
                  imagePath,
                  fit: BoxFit.cover,
                  alignment: Alignment(0.0, -0.3),
                  errorBuilder: (context, error, stackTrace) {
                    print("Error loading image $imagePath: $error");
                    return Container(
                      color: Colors.grey[300],
                      child:
                          Icon(Icons.person, size: 50, color: Colors.grey[600]),
                    );
                  },
                ),
              ),
            ),
          ),
          // Text content
          Expanded(
            flex: 2, // Allocate less space for the text
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Adjust text size based on available width
                  final maxWidth = constraints.maxWidth;
                  final nameSize = maxWidth < 150 ? 14.0 : 16.0;
                  final roleSize = maxWidth < 150 ? 12.0 : 14.0;
                  final bioSize = maxWidth < 150 ? 10.0 : 12.0;

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: nameSize,
                          color: deepPurple,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 4),
                      Text(
                        role,
                        style: TextStyle(
                          color: coral,
                          fontSize: roleSize,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 6),
                      Text(
                        bio,
                        style: TextStyle(
                          fontSize: bioSize,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildValueCard(String title, String description, IconData icon) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      margin: EdgeInsets.only(bottom: 15),
      child: Container(
        padding: EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: peach.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: coral, size: 24),
            ),
            SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: deepPurple,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievement(String year, String achievement) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: coral.withOpacity(0.2),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              year,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: coral,
                fontSize: 14,
              ),
            ),
          ),
          SizedBox(width: 15),
          Expanded(
            child: Text(
              achievement,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[800],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestimonialCard(
      String testimonial, String name, String location, double rating) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      margin: EdgeInsets.only(bottom: 15),
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.format_quote, color: coral, size: 24),
                SizedBox(width: 5),
                Expanded(child: Container()),
                _buildRatingStars(rating),
              ],
            ),
            SizedBox(height: 10),
            Text(
              testimonial,
              style: TextStyle(
                fontSize: 16,
                fontStyle: FontStyle.italic,
                color: Colors.grey[800],
                height: 1.5,
              ),
            ),
            SizedBox(height: 15),
            Row(
              children: [
                Icon(Icons.person, color: warmPurple, size: 20),
                SizedBox(width: 8),
                Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: deepPurple,
                  ),
                ),
                SizedBox(width: 5),
                Text(
                  "•",
                  style: TextStyle(color: Colors.grey),
                ),
                SizedBox(width: 5),
                Text(
                  location,
                  style: TextStyle(
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingStars(double rating) {
    return Row(
      children: List.generate(5, (index) {
        if (index < rating.floor()) {
          return Icon(Icons.star, color: Color(0xFFFFD700), size: 18);
        } else if (index < rating.ceil() &&
            rating.truncateToDouble() != rating) {
          return Icon(Icons.star_half, color: Color(0xFFFFD700), size: 18);
        } else {
          return Icon(Icons.star_border, color: Color(0xFFFFD700), size: 18);
        }
      }),
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Logout',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: deepPurple,
            ),
          ),
          content: Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              child: Text(
                'Cancel',
                style: TextStyle(color: deepPurple),
              ),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              child: Text(
                'Logout',
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: coral,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                // Navigate to login screen and remove all previous routes
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => LoginScreen()),
                  (Route<dynamic> route) => false,
                );
              },
            ),
          ],
        );
      },
    );
  }
}
