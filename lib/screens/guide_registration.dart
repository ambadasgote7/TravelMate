import 'package:flutter/material.dart';
import 'package:flutter_datetime_picker_plus/flutter_datetime_picker_plus.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:multi_select_flutter/multi_select_flutter.dart';
import 'package:language_picker/language_picker.dart';
import 'package:language_picker/languages.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:country_picker/country_picker.dart';
import 'package:smart_local_guide/screens/login_screen.dart';
import 'package:flutter_datetime_picker_plus/flutter_datetime_picker_plus.dart'
    as datetime_picker;
import 'package:flutter/services.dart';

class GuideRegistration extends StatefulWidget {
  final String? uid;

  const GuideRegistration({Key? key, this.uid}) : super(key: key);

  @override
  _GuideRegistrationState createState() => _GuideRegistrationState();
}

class _GuideRegistrationState extends State<GuideRegistration> {
  final _formKey = GlobalKey<FormState>();
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _step3Key = GlobalKey<FormState>();
  int _currentStep = 0;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Step 1: Basic Info
  String fullName = '';
  DateTime? dateOfBirth;
  String gender = 'Male';
  String phoneNumber = '';
  String email = '';
  String city = '';
  String country = 'India';

  // Step 2: Professional Details
  List<Language> selectedLanguages = [];
  List<String> selectedLocations = [];
  int yearsOfExperience = 0;

  // Step 3: Verification & Payment
  String idProofType = 'Aadhar';
  String idProofNumber = '';
  String paymentMethod = 'Bank Account';
  String accountDetails = '';
  bool agreeToTerms = false;

  final List<String> tourLocationOptions = [
    'Red Fort, Delhi',
    'Qutub Minar, Delhi',
    'India Gate, Delhi',
    'Lotus Temple, Delhi',
    'Humayun\'s Tomb, Delhi',
    'Gateway of India, Mumbai',
    'Marine Drive, Mumbai',
    'Elephanta Caves, Mumbai',
    'Chhatrapati Shivaji Terminus, Mumbai',
    'Juhu Beach, Mumbai',
    'Hawa Mahal, Jaipur',
    'Amber Fort, Jaipur',
    'City Palace, Jaipur',
    'Jantar Mantar, Jaipur',
    'Nahargarh Fort, Jaipur',
    'Taj Mahal, Agra',
    'Agra Fort, Agra',
    'Fatehpur Sikri, Agra',
    'Mehtab Bagh, Agra',
    'Baga Beach, Goa',
    'Basilica of Bom Jesus, Goa',
    'Dudhsagar Falls, Goa',
    'Fort Aguada, Goa',
    'Kashi Vishwanath Temple, Varanasi',
    'Dashashwamedh Ghat, Varanasi',
    'Sarnath, Varanasi',
    'Victoria Memorial, Kolkata',
    'Howrah Bridge, Kolkata',
    'Dakshineswar Kali Temple, Kolkata',
  ];

  final List<String> idProofOptions = [
    'Aadhar',
    'Driving License',
    'Voter ID',
    'Passport',
  ];

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      User? currentUser = _auth.currentUser;
      String userId = widget.uid ?? currentUser?.uid ?? '';

      if (userId.isNotEmpty) {
        if (currentUser != null) {
          setState(() {
            email = currentUser.email ?? '';
          });
        }

        DocumentSnapshot userDoc =
            await _firestore.collection('users').doc(userId).get();

        if (userDoc.exists) {
          Map<String, dynamic> userData =
              userDoc.data() as Map<String, dynamic>;

          setState(() {
            fullName = userData['fullName'] ?? '';
            phoneNumber = userData['phoneNumber'] ?? '';
            city = userData['city'] ?? '';
            country = userData['country'] ?? 'India';
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _step1Key.currentState?.validate() ??
            false && dateOfBirth != null;
      case 1:
        return _step2Key.currentState?.validate() ??
            false &&
                selectedLanguages.isNotEmpty &&
                selectedLocations.isNotEmpty;
      case 2:
        return _step3Key.currentState?.validate() ??
            false && idProofNumber.isNotEmpty && agreeToTerms;
      default:
        return false;
    }
  }

  Future<void> _submitForm() async {
    if (!_validateCurrentStep() || !agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all required fields and accept terms'),
          backgroundColor: Color(0xFFF67280),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      String docId = widget.uid ?? _auth.currentUser?.uid ?? '';

      if (docId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error: User not authenticated'),
            backgroundColor: Color(0xFFF67280),
          ),
        );
        setState(() {
          isLoading = false;
        });
        return;
      }

      Map<String, dynamic> guideData = {
        'uid': docId,
        'fullName': fullName,
        'dateOfBirth': dateOfBirth,
        'gender': gender,
        'phoneNumber': phoneNumber,
        'email': email,
        'city': city,
        'country': country,
        'languages': selectedLanguages
            .map((lang) => {
                  'code': lang.isoCode,
                  'name': lang.name,
                })
            .toList(),
        'tourLocations': selectedLocations,
        'yearsOfExperience': yearsOfExperience,
        'idProofType': idProofType,
        'idProofNumber': idProofNumber,
        'paymentMethod': paymentMethod,
        'accountDetails': accountDetails,
        'agreeToTerms': agreeToTerms,
        'status': 'pending',
        'submittedAt': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('guide_registration_requests')
          .doc(docId)
          .set(guideData);

      await _firestore.collection('guides').doc(docId).set({
        'uid': docId,
        'isRegistered': true,
        'status': 'pending',
        'registrationDate': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _firestore.collection('users').doc(docId).update({
        'hasAppliedAsGuide': true,
        'guideApplicationDate': FieldValue.serverTimestamp(),
      });

      setState(() {
        isLoading = false;
      });

      // Show success dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text("Registration Successful"),
            content: Text("Wait for confirmation from administrators."),
            actions: [
              TextButton(
                child: Text("OK"),
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => LoginScreen()),
                    (Route<dynamic> route) => false,
                  );
                },
              ),
            ],
          );
        },
      );
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error submitting registration: ${e.toString()}'),
          backgroundColor: Color(0xFFF67280),
        ),
      );
    }
  }

  String? _validateIdProofNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'ID proof number is required';
    }

    switch (idProofType) {
      case 'Aadhar':
        if (!RegExp(r'^[0-9]{12}$').hasMatch(value)) {
          return 'Aadhar must be 12 digits';
        }
        break;
      case 'Driving License':
        if (!RegExp(r'^[A-Z0-9]{10,16}$').hasMatch(value)) {
          return 'Driving License must be 10-16 alphanumeric characters';
        }
        break;
      case 'Voter ID':
        if (!RegExp(r'^[A-Z]{3}[0-9]{7}$').hasMatch(value)) {
          return 'Voter ID must be 3 letters followed by 7 digits';
        }
        break;
      case 'Passport':
        if (!RegExp(r'^[A-Z][0-9]{7}$').hasMatch(value)) {
          return 'Passport must be 1 letter followed by 7 digits';
        }
        break;
    }
    return null;
  }

  Widget _buildBasicInfoStep() {
    return Form(
      key: _step1Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Personal Information',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF6C5B7B),
                  )),
              ElevatedButton.icon(
                icon: Icon(Icons.logout, color: Colors.white),
                label: Text('Logout', style: TextStyle(color: Colors.white)),
                onPressed: () async {
                  await _auth.signOut();
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => LoginScreen()),
                    (Route<dynamic> route) => false,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF6C5B7B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
          TextFormField(
            initialValue: fullName,
            decoration: InputDecoration(
              labelText: 'Full Name',
              labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFFC06C84)),
              ),
              fillColor: Colors.white.withOpacity(0.8),
              filled: true,
              prefixIcon: Icon(Icons.person, color: Color(0xFFC06C84)),
            ),
            validator: (value) =>
                value!.isEmpty ? 'Please enter your full name' : null,
            onChanged: (value) => setState(() => fullName = value),
          ),
          SizedBox(height: 15),
          Text('Date of Birth',
              style: TextStyle(fontSize: 16, color: Color(0xFF6C5B7B))),
          SizedBox(height: 5),
          GestureDetector(
            onTap: () {
              DatePicker.showDatePicker(
                context,
                showTitleActions: true,
                minTime: DateTime(1950, 1, 1),
                maxTime: DateTime.now().subtract(Duration(days: 365 * 18)),
                theme: datetime_picker.DatePickerTheme(
                  backgroundColor: Color(0xFFF8B195),
                  itemStyle: TextStyle(color: Colors.white),
                  doneStyle: TextStyle(color: Colors.white),
                  cancelStyle: TextStyle(color: Colors.white),
                ),
                onConfirm: (date) {
                  setState(() {
                    dateOfBirth = date;
                  });
                },
              );
            },
            child: Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.8),
                border: Border.all(color: Color(0xFFC06C84)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today, color: Color(0xFFC06C84)),
                  SizedBox(width: 10),
                  Text(
                    dateOfBirth != null
                        ? DateFormat('yyyy-MM-dd').format(dateOfBirth!)
                        : 'Select Date of Birth',
                    style: TextStyle(color: Colors.black87),
                  ),
                ],
              ),
            ),
          ),
          if (dateOfBirth == null)
            Padding(
              padding: EdgeInsets.only(top: 5),
              child: Text('Date of birth is required',
                  style: TextStyle(color: Colors.red, fontSize: 12)),
            ),
          SizedBox(height: 15),
          DropdownButtonFormField<String>(
            decoration: InputDecoration(
              labelText: 'Gender',
              labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFFC06C84)),
              ),
              fillColor: Colors.white.withOpacity(0.8),
              filled: true,
              prefixIcon: Icon(Icons.transgender, color: Color(0xFFC06C84)),
            ),
            value: gender,
            items: ['Male', 'Female', 'Other'].map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value, style: TextStyle(color: Colors.black87)),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                gender = value!;
              });
            },
            validator: (value) =>
                value == null ? 'Please select your gender' : null,
          ),
          SizedBox(height: 15),
          IntlPhoneField(
            decoration: InputDecoration(
              labelText: 'Phone Number',
              labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFFC06C84)),
              ),
              fillColor: Colors.white.withOpacity(0.8),
              filled: true,
            ),
            initialCountryCode: 'IN',
            onChanged: (phone) {
              setState(() {
                phoneNumber = phone.completeNumber;
              });
            },
            validator: (value) => value == null || value.number.isEmpty
                ? 'Please enter your phone number'
                : null,
          ),
          SizedBox(height: 15),
          TextFormField(
            decoration: InputDecoration(
              labelText: 'Email',
              labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFFC06C84)),
              ),
              fillColor: Colors.white.withOpacity(0.5),
              filled: true,
              prefixIcon: Icon(Icons.email, color: Color(0xFFC06C84)),
            ),
            initialValue: email,
            readOnly: true,
            enabled: false,
          ),
          SizedBox(height: 15),
          TextFormField(
            initialValue: city,
            decoration: InputDecoration(
              labelText: 'City',
              labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFFC06C84)),
              ),
              fillColor: Colors.white.withOpacity(0.8),
              filled: true,
              prefixIcon: Icon(Icons.location_city, color: Color(0xFFC06C84)),
            ),
            validator: (value) =>
                value!.isEmpty ? 'Please enter your city' : null,
            onChanged: (value) => setState(() => city = value),
          ),
          SizedBox(height: 15),
          TextButton(
            onPressed: () {
              showCountryPicker(
                context: context,
                showPhoneCode: false,
                onSelect: (country) {
                  setState(() {
                    this.country = country.name;
                  });
                },
                countryListTheme: CountryListThemeData(
                  backgroundColor: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(10),
                    topRight: Radius.circular(10),
                  ),
                  inputDecoration: InputDecoration(
                    hintText: 'Search',
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFFC06C84)),
                    ),
                  ),
                ),
              );
            },
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.8),
                border: Border.all(color: Color(0xFFC06C84)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.flag, color: Color(0xFFC06C84)),
                  SizedBox(width: 10),
                  Text(
                    country.isEmpty ? 'Select Country' : country,
                    style: TextStyle(color: Colors.black87),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (_validateCurrentStep()) {
                  setState(() {
                    _currentStep += 1;
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Please complete all required fields in this step'),
                      backgroundColor: Color(0xFFF67280),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFF67280),
                padding: EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 5,
              ),
              child: Text(
                'NEXT',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfessionalDetailsStep() {
    return Form(
      key: _step2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Professional Details',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF6C5B7B),
              )),
          SizedBox(height: 20),
          Text('Languages Spoken',
              style: TextStyle(fontSize: 16, color: Color(0xFF6C5B7B))),
          SizedBox(height: 5),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.8),
              border: Border.all(color: Color(0xFFC06C84)),
              borderRadius: BorderRadius.circular(10),
            ),
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LanguagePickerDropdown(
                  initialValue: selectedLanguages.isNotEmpty
                      ? selectedLanguages.first
                      : null,
                  onValuePicked: (Language language) {
                    if (!selectedLanguages.contains(language)) {
                      setState(() {
                        selectedLanguages.add(language);
                      });
                    }
                  },
                ),
                SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: selectedLanguages.map((language) {
                    return Chip(
                      label: Text(language.name,
                          style: TextStyle(color: Colors.white)),
                      backgroundColor: Color(0xFFC06C84),
                      deleteIconColor: Colors.white,
                      onDeleted: () {
                        setState(() {
                          selectedLanguages.remove(language);
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          if (selectedLanguages.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: 5),
              child: Text('At least one language is required',
                  style: TextStyle(color: Colors.red, fontSize: 12)),
            ),
          SizedBox(height: 15),
          Text('Tour Locations',
              style: TextStyle(fontSize: 16, color: Color(0xFF6C5B7B))),
          SizedBox(height: 5),
          MultiSelectDialogField<String>(
            items: tourLocationOptions
                .map((location) => MultiSelectItem<String>(location, location))
                .toList(),
            title: Text("Select Tour Locations",
                style: TextStyle(color: Color(0xFF6C5B7B))),
            buttonText: Text("Select Tour Locations",
                style: TextStyle(color: Color(0xFF6C5B7B))),
            initialValue: selectedLocations,
            validator: (values) => values == null || values.isEmpty
                ? 'Select at least one location'
                : null,
            onConfirm: (values) {
              setState(() {
                selectedLocations = values;
              });
            },
            chipDisplay: MultiSelectChipDisplay(
              chipColor: Color(0xFFC06C84),
              textStyle: TextStyle(color: Colors.white),
              onTap: (item) {
                setState(() {
                  selectedLocations.remove(item);
                });
              },
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.8),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Color(0xFFC06C84)),
            ),
            buttonIcon: Icon(Icons.arrow_drop_down, color: Color(0xFFC06C84)),
          ),
          if (selectedLocations.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: 5),
              child: Text('At least one location is required',
                  style: TextStyle(color: Colors.red, fontSize: 12)),
            ),
          SizedBox(height: 15),
          DropdownButtonFormField<int>(
            decoration: InputDecoration(
              labelText: 'Years of Experience',
              labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFFC06C84)),
              ),
              fillColor: Colors.white.withOpacity(0.8),
              filled: true,
              prefixIcon: Icon(Icons.work, color: Color(0xFFC06C84)),
            ),
            value: yearsOfExperience,
            items: List.generate(21, (index) => index).map((int value) {
              return DropdownMenuItem<int>(
                value: value,
                child: Text(value.toString(),
                    style: TextStyle(color: Colors.black87)),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                yearsOfExperience = value!;
              });
            },
            validator: (value) =>
                value == null ? 'Please select your years of experience' : null,
          ),
          SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _currentStep -= 1;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: Color(0xFFC06C84)),
                    ),
                  ),
                  child: Text(
                    'BACK',
                    style: TextStyle(
                      color: Color(0xFFC06C84),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 15),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    if (_validateCurrentStep()) {
                      setState(() {
                        _currentStep += 1;
                      });
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Please complete all required fields in this step'),
                          backgroundColor: Color(0xFFF67280),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFFF67280),
                    padding: EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 5,
                  ),
                  child: Text(
                    'NEXT',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationPaymentStep() {
    return Form(
      key: _step3Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Verification & Payment',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF6C5B7B),
              )),
          SizedBox(height: 20),
          DropdownButtonFormField<String>(
            decoration: InputDecoration(
              labelText: 'ID Proof Type',
              labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFFC06C84)),
              ),
              fillColor: Colors.white.withOpacity(0.8),
              filled: true,
              prefixIcon: Icon(Icons.verified_user, color: Color(0xFFC06C84)),
            ),
            value: idProofType,
            items: idProofOptions.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value, style: TextStyle(color: Colors.black87)),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                idProofType = value!;
                idProofNumber = ''; // Reset ID number when type changes
              });
            },
            validator: (value) =>
                value == null ? 'Please select your ID proof type' : null,
          ),
          SizedBox(height: 15),
          TextFormField(
            decoration: InputDecoration(
              labelText: 'ID Proof Number',
              labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFFC06C84)),
              ),
              fillColor: Colors.white.withOpacity(0.8),
              filled: true,
              prefixIcon: Icon(Icons.credit_card, color: Color(0xFFC06C84)),
              hintText: idProofType == 'Aadhar'
                  ? '12 digits'
                  : idProofType == 'Driving License'
                      ? 'Alphanumeric 10-16 chars'
                      : idProofType == 'Voter ID'
                          ? '3 letters + 7 digits'
                          : 'Letter + 7 digits',
            ),
            validator: _validateIdProofNumber,
            onChanged: (value) => setState(() => idProofNumber = value),
            // Format input according to ID type
            inputFormatters: idProofType == 'Aadhar'
                ? [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12)
                  ]
                : idProofType == 'Passport'
                    ? [
                        FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9]')),
                        LengthLimitingTextInputFormatter(8)
                      ]
                    : idProofType == 'Voter ID'
                        ? [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'[A-Z0-9]')),
                            LengthLimitingTextInputFormatter(10)
                          ]
                        : [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'[A-Z0-9]')),
                            LengthLimitingTextInputFormatter(16)
                          ],
          ),
          SizedBox(height: 15),
          DropdownButtonFormField<String>(
            decoration: InputDecoration(
              labelText: 'Payment Method',
              labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFFC06C84)),
              ),
              fillColor: Colors.white.withOpacity(0.8),
              filled: true,
              prefixIcon: Icon(Icons.payment, color: Color(0xFFC06C84)),
            ),
            value: paymentMethod,
            items: ['Bank Account', 'UPI', 'PayTM', 'Google Pay']
                .map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value, style: TextStyle(color: Colors.black87)),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                paymentMethod = value!;
              });
            },
            validator: (value) =>
                value == null ? 'Please select your payment method' : null,
          ),
          SizedBox(height: 15),
          TextFormField(
            decoration: InputDecoration(
              labelText: 'Account Details',
              labelStyle: TextStyle(color: Color(0xFF6C5B7B)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Color(0xFFC06C84)),
              ),
              fillColor: Colors.white.withOpacity(0.8),
              filled: true,
              prefixIcon: Icon(Icons.account_balance, color: Color(0xFFC06C84)),
              hintText: paymentMethod == 'Bank Account'
                  ? 'Account Number'
                  : paymentMethod == 'UPI'
                      ? 'UPI ID'
                      : paymentMethod == 'PayTM'
                          ? 'Mobile Number'
                          : 'Mobile Number',
            ),
            validator: (value) =>
                value!.isEmpty ? 'Please enter your account details' : null,
            onChanged: (value) => setState(() => accountDetails = value),
          ),
          SizedBox(height: 20),
          CheckboxListTile(
            title: Text(
              'I agree to the terms and conditions',
              style: TextStyle(fontSize: 16, color: Color(0xFF6C5B7B)),
            ),
            value: agreeToTerms,
            activeColor: Color(0xFFC06C84),
            checkColor: Colors.white,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: (value) {
              setState(() {
                agreeToTerms = value!;
              });
            },
            tileColor: Colors.transparent,
          ),
          if (!agreeToTerms)
            Padding(
              padding: EdgeInsets.only(top: 5),
              child: Text('You must agree to the terms and conditions',
                  style: TextStyle(color: Colors.red, fontSize: 12)),
            ),
          SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _currentStep -= 1;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: Color(0xFFC06C84)),
                    ),
                  ),
                  child: Text(
                    'BACK',
                    style: TextStyle(
                      color: Color(0xFFC06C84),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 15),
              Expanded(
                child: ElevatedButton(
                  onPressed: isLoading ? null : _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFFF67280),
                    padding: EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 5,
                  ),
                  child: isLoading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'REGISTER NOW',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF8B195).withOpacity(0.3),
      appBar: AppBar(
        title: Text(
          'Guide Registration',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Color(0xFF6C5B7B),
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildPageIndicator(0, "Personal"),
                    _buildSeparator(),
                    _buildPageIndicator(1, "Professional"),
                    _buildSeparator(),
                    _buildPageIndicator(2, "Verification"),
                  ],
                ),
                SizedBox(height: 30),
                if (_currentStep == 0) _buildBasicInfoStep(),
                if (_currentStep == 1) _buildProfessionalDetailsStep(),
                if (_currentStep == 2) _buildVerificationPaymentStep(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageIndicator(int pageIndex, String label) {
    bool isActive = _currentStep == pageIndex;
    bool isPast = _currentStep > pageIndex;

    return Column(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: isPast
                ? Color(0xFF6C5B7B)
                : (isActive ? Color(0xFFF67280) : Colors.grey.shade300),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: isPast
                ? Icon(Icons.check, color: Colors.white, size: 16)
                : Text(
                    '${pageIndex + 1}',
                    style: TextStyle(
                      color: isActive ? Colors.white : Colors.grey.shade700,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(
            color: isActive ? Color(0xFF6C5B7B) : Colors.grey.shade700,
            fontSize: 12,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildSeparator() {
    return Container(
      width: 30,
      height: 2,
      color: Colors.grey.shade300,
      margin: EdgeInsets.symmetric(horizontal: 5),
    );
  }
}
