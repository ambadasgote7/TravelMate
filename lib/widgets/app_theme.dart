import 'package:flutter/material.dart';

class AppTheme {
  // Primary colors - Using a purple/violet palette
  static const Color primaryColor = Color(0xFF7C4DFF);
  static const Color primaryGradientStart = Color(0xFF7C4DFF);
  static const Color primaryGradientEnd = Color(0xFFB388FF);
  
  // Secondary colors
  static const Color secondaryColor = Color(0xFFFF4081);
  
  // Text colors
  static const Color textPrimaryColor = Color(0xFF212121);
  static const Color textSecondaryColor = Color(0xFF757575);
  
  // Background colors
  static const Color scaffoldBackground = Color(0xFFF8F8F8);
  static const Color cardBackground = Colors.white;
  static const Color inputBackground = Color(0xFFF3F3F3);
  
  // Feedback colors
  static const Color successColor = Color(0xFF00C853);
  static const Color errorColor = Color(0xFFFF5252);
  static const Color warningColor = Color(0xFFFFD740);
  
  // Button colors
  static const Color buttonTextColor = Colors.white;
  
  // Input field theme
  static InputDecorationTheme inputDecorationTheme = InputDecorationTheme(
    filled: true,
    fillColor: inputBackground,
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: primaryColor, width: 1.5),
    ),
    labelStyle: TextStyle(color: textSecondaryColor),
    hintStyle: TextStyle(color: textSecondaryColor.withOpacity(0.5)),
  );
  
  // Button theme
  static ButtonStyle elevatedButtonStyle = ElevatedButton.styleFrom(
    backgroundColor: primaryColor,
    foregroundColor: buttonTextColor,
    padding: EdgeInsets.symmetric(vertical: 16),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    ),
    elevation: 0,
  );
}