import 'package:flutter/material.dart';

class CustomFloatingButton extends StatelessWidget {
  String heroTag;
  IconData icon;
  VoidCallback onPressed;
  CustomFloatingButton({
    required this.heroTag,
    required this.icon,
    required this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.small(
      onPressed: onPressed,
      heroTag: heroTag,
      // ignore: deprecated_member_use
      backgroundColor: Colors.black.withOpacity(0.7),
      child: Icon(icon, color: Colors.white),
    );
  }
}
