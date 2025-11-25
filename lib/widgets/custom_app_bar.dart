import 'package:flutter/material.dart';
import 'app_theme.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  const CustomAppBar({Key? key, required this.title}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        title,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppTheme.textPrimaryColor,
        ),
      ),
      backgroundColor: AppTheme.primaryColor,
      centerTitle: true,
      elevation: 4,
      iconTheme: IconThemeData(color: AppTheme.textPrimaryColor),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight); // Standard app bar height
}