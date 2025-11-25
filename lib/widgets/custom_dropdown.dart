import 'package:flutter/material.dart';
import 'app_theme.dart';

class CustomDropdown extends StatelessWidget {
  final String? value;
  final String label;
  final List<String> items;
  final Function(String?) onChanged;
  final IconData? icon;

  const CustomDropdown({
    Key? key,
    required this.value,
    required this.label,
    required this.items,
    required this.onChanged,
    this.icon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: AppTheme.inputBackground,
      ),
      child: DropdownButtonFormField<String>(
        value: value,
        icon: Icon(Icons.arrow_drop_down, color: AppTheme.textSecondaryColor),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: icon != null ? Icon(icon, color: AppTheme.textSecondaryColor) : Icon(Icons.person_outline, color: AppTheme.textSecondaryColor),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.transparent,
          labelStyle: TextStyle(color: AppTheme.textSecondaryColor),
        ),
        style: TextStyle(color: AppTheme.textPrimaryColor),
        dropdownColor: Colors.white,
        items: items.map<DropdownMenuItem<String>>((String value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(value),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }
}