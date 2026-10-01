import 'package:flutter/material.dart';

/// Reusable styled form field for profile screens.
///
/// Includes icon, label, optional validation, and edit mode styling.
class ProfileFormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool enabled;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;

  const ProfileFormField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    required this.enabled,
    this.validator,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: enabled ? Colors.white : Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: enabled ? Colors.blue[200]! : Colors.grey[300]!,
        ),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: const Color.fromRGBO(33, 150, 243, 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        validator: validator,
        keyboardType: keyboardType,
        style: TextStyle(
          color: enabled ? Colors.black : Colors.grey[600],
          fontSize: 16,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: enabled ? Colors.blue[600] : Colors.grey[500],
          ),
          prefixIcon: Icon(
            icon,
            color: enabled ? Colors.blue[600] : Colors.grey[400],
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
      ),
    );
  }
}

/// Reusable styled dropdown field for profile screens.
///
/// Includes icon, label, and edit mode styling.
class ProfileDropdownField extends StatelessWidget {
  final String? value;
  final String label;
  final IconData icon;
  final bool enabled;
  final List<String> items;
  final Function(String?) onChanged;

  const ProfileDropdownField({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    required this.enabled,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: enabled ? Colors.white : Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: enabled ? Colors.blue[200]! : Colors.grey[300]!,
        ),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: const Color.fromRGBO(33, 150, 243, 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: DropdownButtonFormField<String>(
        initialValue: (value != null && items.contains(value)) ? value : null,
        onChanged: enabled ? onChanged : null,
        items: items.map((String item) {
          return DropdownMenuItem<String>(value: item, child: Text(item));
        }).toList(),
        style: TextStyle(
          color: enabled ? Colors.black : Colors.grey[600],
          fontSize: 16,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: enabled ? Colors.blue[600] : Colors.grey[500],
          ),
          prefixIcon: Icon(
            icon,
            color: enabled ? Colors.blue[600] : Colors.grey[400],
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
        dropdownColor: Colors.white,
        isExpanded: true,
      ),
    );
  }
}

/// Reusable action button for profile header.
class ProfileActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  const ProfileActionButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: const Color.fromRGBO(255, 255, 255, 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color.fromRGBO(255, 255, 255, 0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
