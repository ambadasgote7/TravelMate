import 'package:flutter/material.dart';
import 'package:language_picker/languages.dart';
import 'package:smart_local_guide/screens/about_us.dart';
import 'package:smart_local_guide/screens/contact_page.dart';
import 'package:smart_local_guide/screens/login_screen.dart';
import 'package:smart_local_guide/screens/services_page.dart';
import 'package:smart_local_guide/screens/tourist_chatbot.dart';
import 'request_tour.dart';

// User model to store logged-in user data
class UserModel {
  final String uid;
  final String name;
  final String email;
  final String mobile;
  final bool isVerified;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.mobile,
    required this.isVerified,
  });
}

class TouristDashboard extends StatefulWidget {
  final UserModel user;

  TouristDashboard({required this.user});

  @override
  _TouristDashboardState createState() => _TouristDashboardState();
}

class _TouristDashboardState extends State<TouristDashboard> {
  TextEditingController _tourLocationController = TextEditingController();
  String? _selectedDuration;
  List<Language> _selectedLanguages = [];
  int _currentIndex = 0;

  // App color scheme
  final Color peach = Color(0xFFF8B195);
  final Color coral = Color(0xFFF67280);
  final Color warmPurple = Color(0xFFC06C84);
  final Color deepPurple = Color(0xFF6C5B7B);

  final List<String> tourLocations = [
    // Delhi
    'Red Fort, Delhi',
    'Qutub Minar, Delhi',
    'India Gate, Delhi',
    'Lotus Temple, Delhi',
    'Humayun\'s Tomb, Delhi',

    // Mumbai
    'Gateway of India, Mumbai',
    'Marine Drive, Mumbai',
    'Elephanta Caves, Mumbai',
    'Chhatrapati Shivaji Terminus, Mumbai',
    'Juhu Beach, Mumbai',

    // Jaipur
    'Hawa Mahal, Jaipur',
    'Amber Fort, Jaipur',
    'City Palace, Jaipur',
    'Jantar Mantar, Jaipur',
    'Nahargarh Fort, Jaipur',

    // Agra
    'Taj Mahal, Agra',
    'Agra Fort, Agra',
    'Fatehpur Sikri, Agra',
    'Mehtab Bagh, Agra',

    // Goa
    'Baga Beach, Goa',
    'Basilica of Bom Jesus, Goa',
    'Dudhsagar Falls, Goa',
    'Fort Aguada, Goa',

    // Varanasi
    'Kashi Vishwanath Temple, Varanasi',
    'Dashashwamedh Ghat, Varanasi',
    'Sarnath, Varanasi',

    // Kolkata
    'Victoria Memorial, Kolkata',
    'Howrah Bridge, Kolkata',
    'Dakshineswar Kali Temple, Kolkata',
  ];

  final List<String> durationOptions = [
    '1 hour',
    '2 hours',
    '3 hours',
    '4 hours',
    '5 hours',
    '6 hours',
    '7 hours',
    '8 hours',
    '9 hours',
    '10 hours',
    '11 hours',
    '12 hours',
    '12+ hours'
  ];

  // Image URLs for featured destinations
  final Map<String, String> destinationImages = {
    'Taj Mahal':
        'https://images.unsplash.com/photo-1564507592333-c60657eea523?ixlib=rb-1.2.1&auto=format&fit=crop&w=500&q=80',
    'Gateway of India':
        'https://www.istockphoto.com/photo/gateway-to-india-at-night-gm1825372500-550381016?utm_campaign=srp_photos_top&utm_content=https%3A%2F%2Funsplash.com%2Fs%2Fphotos%2Fgateway-of-india&utm_medium=affiliate&utm_source=unsplash&utm_term=gateway+of+india%3A%3A%3A',
    'Red Fort':
        'https://images.unsplash.com/photo-1587474260584-136574528ed5?ixlib=rb-1.2.1&auto=format&fit=crop&w=500&q=80',
    'Amber Fort':
        'https://images.unsplash.com/photo-1580502304784-8985b7eb7260?ixlib=rb-1.2.1&auto=format&fit=crop&w=500&q=80',
  };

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
          "TravelMate -Your Smart Local Guide",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.white,
          ),
        ),
        actions: [
          // Chatbot button
          Padding(
            padding: EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.chat, color: Colors.white),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => TouristChatbot()),
                );
              },
              tooltip: 'Tourist Guide Assistant',
            ),
          ),
          // Profile button
          Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: IconButton(
              icon: Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.person, color: Colors.white),
              ),
              onPressed: () {
                _showProfileDialog(context);
              },
              tooltip: 'Profile',
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [peach.withOpacity(0.3), coral.withOpacity(0.2)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Welcome message
                Container(
                  margin: EdgeInsets.only(bottom: 20),
                  padding: EdgeInsets.all(16),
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
                        "Welcome, ${widget.user.name}",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Find your perfect local guide for an unforgettable experience!",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),

                // Tour Planning Card
                Card(
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: deepPurple.withOpacity(0.2),
                          blurRadius: 10,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.map, color: coral),
                            SizedBox(width: 10),
                            Text(
                              "Plan Your Tour",
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: deepPurple,
                              ),
                            ),
                          ],
                        ),
                        Divider(color: peach, thickness: 1.5, height: 30),
                        SizedBox(height: 10),

                        // Tour Location Field
                        Autocomplete<String>(
                          optionsBuilder: (TextEditingValue textEditingValue) {
                            if (textEditingValue.text.isEmpty) {
                              return const Iterable<String>.empty();
                            }
                            return tourLocations.where((String option) {
                              return option.toLowerCase().contains(
                                  textEditingValue.text.toLowerCase());
                            });
                          },
                          onSelected: (String selection) {
                            _tourLocationController.text = selection;
                          },
                          fieldViewBuilder: (
                            BuildContext context,
                            TextEditingController fieldTextEditingController,
                            FocusNode fieldFocusNode,
                            VoidCallback onFieldSubmitted,
                          ) {
                            _tourLocationController =
                                fieldTextEditingController;
                            return TextField(
                              controller: fieldTextEditingController,
                              focusNode: fieldFocusNode,
                              decoration: InputDecoration(
                                labelText: "Tour Location",
                                labelStyle: TextStyle(color: coral),
                                prefixIcon:
                                    Icon(Icons.location_on, color: coral),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide:
                                      BorderSide(color: coral.withOpacity(0.5)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: coral),
                                ),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                hintText: "Search for a tourist location",
                              ),
                            );
                          },
                        ),
                        SizedBox(height: 20),

                        // Duration Dropdown
                        DropdownButtonFormField<String>(
                          decoration: InputDecoration(
                            labelText: "Duration",
                            labelStyle: TextStyle(color: warmPurple),
                            prefixIcon:
                                Icon(Icons.access_time, color: warmPurple),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                  color: warmPurple.withOpacity(0.5)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: warmPurple),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                          ),
                          value: _selectedDuration,
                          items: durationOptions.map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            );
                          }).toList(),
                          onChanged: (newValue) {
                            setState(() {
                              _selectedDuration = newValue;
                            });
                          },
                          hint: Text("Select tour duration"),
                          dropdownColor: Colors.white,
                        ),
                        SizedBox(height: 20),

                        // Multi-Language Selection
                        InputDecorator(
                          decoration: InputDecoration(
                            labelText: "Languages",
                            labelStyle: TextStyle(color: deepPurple),
                            prefixIcon: Icon(Icons.language, color: deepPurple),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                  color: deepPurple.withOpacity(0.5)),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                          ),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              ElevatedButton(
                                onPressed: _showLanguagePickerDialog,
                                child: Text("Select Languages",
                                    style: TextStyle(color: Colors.white)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: deepPurple,
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                              ..._selectedLanguages
                                  .map((language) => Chip(
                                        label: Text(language.name,
                                            style:
                                                TextStyle(color: Colors.white)),
                                        backgroundColor: coral,
                                        deleteIconColor: Colors.white,
                                        onDeleted: () {
                                          setState(() {
                                            _selectedLanguages.remove(language);
                                          });
                                        },
                                      ))
                                  .toList(),
                            ],
                          ),
                        ),
                        SizedBox(height: 30),

                        // Search for Guide Button
                        Container(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              if (_validateFields()) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => RequestTourPage(
                                      location: _tourLocationController.text,
                                      duration: _selectedDuration!,
                                      languages: _selectedLanguages
                                          .map((lang) => lang.name)
                                          .toList(),
                                    ),
                                  ),
                                );
                              }
                            },
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                "SEARCH FOR GUIDE",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: coral,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Featured Destinations
                SizedBox(height: 30),
                Text(
                  "Featured Destinations",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: deepPurple,
                  ),
                ),
                SizedBox(height: 15),
                Container(
                  height: 255, // Increased height to prevent overflow
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _buildFixedDestinationCard(
                          "Taj Mahal", "Agra", "One of the seven wonders"),
                      _buildFixedDestinationCard(
                          "Gateway of India", "Mumbai", "Historic monument"),
                      _buildFixedDestinationCard(
                          "Red Fort", "Delhi", "UNESCO heritage site"),
                      _buildFixedDestinationCard(
                          "Amber Fort", "Jaipur", "Historic fortress"),
                    ],
                  ),
                ),
              ],
            ),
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
              _buildNavItem(Icons.info, "About Us", 2),
              _buildNavItem(Icons.contact_mail, "Contact", 3),
              _buildNavItem(Icons.logout, "Logout", 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    bool isSelected = _currentIndex == index;

    return InkWell(
      onTap: () {
        if (index == 4) {
          _showLogoutConfirmation(context);
        } else {
          setState(() {
            _currentIndex = index;
          });

          switch (index) {
            case 0: // Home - current page
              break;
            case 1: // Services
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => ServicesPage(user: widget.user)),
              );
              break;
            case 2: // About Us
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => AboutUsPage(user: widget.user)),
              );
              break;
            case 3: // Contact
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => ContactPage(user: widget.user)),
              );
              break;
          }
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

  Widget _buildFixedDestinationCard(
      String name, String location, String description) {
    // Fallback image URL if the main one fails
    const String fallbackImage = 'https://via.placeholder.com/160x120';

    // Hard-coded image URLs to ensure they work
    String imageUrl;
    if (name == "Taj Mahal") {
      imageUrl =
          'https://images.unsplash.com/photo-1564507592333-c60657eea523?ixlib=rb-1.2.1&auto=format&fit=crop&w=500&q=80';
    } else if (name == "Gateway of India") {
      imageUrl =
          'https://images.unsplash.com/photo-1548013146-72479768bada?ixlib=rb-1.2.1&auto=format&fit=crop&w=500&q=80';
    } else if (name == "Red Fort") {
      imageUrl =
          'https://images.unsplash.com/photo-1587474260584-136574528ed5?ixlib=rb-1.2.1&auto=format&fit=crop&w=500&q=80';
    } else if (name == "Amber Fort") {
      imageUrl =
          'https://images.unsplash.com/photo-1580502304784-8985b7eb7260?ixlib=rb-1.2.1&auto=format&fit=crop&w=500&q=80';
    } else {
      imageUrl = fallbackImage;
    }

    return Container(
      width: 160,
      height: 235, // Fixed height to prevent overflow
      margin: EdgeInsets.only(right: 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Image section with ClipRRect
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
            child: Image.network(
              imageUrl,
              height: 120,
              width: 160,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                print("Error loading image for $name: $error");
                return Container(
                  height: 120,
                  width: 160,
                  color: Colors.grey[300],
                  child: Center(
                    child: Icon(Icons.image_not_supported,
                        color: Colors.grey[600]),
                  ),
                );
              },
            ),
          ),
          // Text content section with reduced padding
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(15)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: deepPurple,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 2), // Reduced spacing
                  Text(
                    location,
                    style: TextStyle(
                      fontSize: 14,
                      color: warmPurple,
                    ),
                  ),
                  SizedBox(height: 2), // Reduced spacing
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showProfileDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 8,
          child: Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.white, Colors.white, peach.withOpacity(0.2)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [coral, warmPurple],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white,
                    child: Text(
                      widget.user.name[0].toUpperCase(),
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: deepPurple,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Text(
                  widget.user.name,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: deepPurple,
                  ),
                ),
                SizedBox(height: 5),
                if (widget.user.isVerified)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified, color: coral, size: 16),
                      SizedBox(width: 5),
                      Text(
                        "Verified Account",
                        style: TextStyle(
                          color: coral,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                SizedBox(height: 20),
                _buildProfileInfoRow(Icons.email, widget.user.email),
                SizedBox(height: 10),
                _buildProfileInfoRow(Icons.phone, widget.user.mobile),
                SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text(
                    "Close",
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: coral,
                    padding: EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: warmPurple, size: 18),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 16,
              color: Colors.black87,
            ),
          ),
        ),
      ],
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

  void _showLanguagePickerDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'Select Languages',
                style: TextStyle(
                  color: deepPurple,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Container(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: Languages.defaultLanguages.map((language) {
                      return CheckboxListTile(
                        title: Text(language.name),
                        value: _selectedLanguages.contains(language),
                        activeColor: coral,
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: (bool? selected) {
                          setStateDialog(() {
                            if (selected == true) {
                              if (!_selectedLanguages.contains(language)) {
                                _selectedLanguages.add(language);
                              }
                            } else {
                              _selectedLanguages.remove(language);
                            }
                          });
                          // Also update the main widget state
                          setState(() {});
                        },
                      );
                    }).toList(),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  child: Text(
                    'Done',
                    style: TextStyle(color: coral),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  bool _validateFields() {
    if (_tourLocationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Please select a tour location"),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
    if (_selectedDuration == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Please select a duration"),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
    if (_selectedLanguages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Please select at least one language"),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
    return true;
  }
}
