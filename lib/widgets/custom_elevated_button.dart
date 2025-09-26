import 'package:flutter/material.dart';

class CustomElevatedButton extends StatelessWidget {
  String buttonText;
  VoidCallback onPressed;
  IconData? icon;

  CustomElevatedButton({
    required this.buttonText,
    required this.onPressed,
    this.icon,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          fixedSize: Size(235, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          // ignore: deprecated_member_use
          backgroundColor: Colors.black.withOpacity(0.7),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon != null
                ? Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Icon(icon, size: 20, color: Colors.white),
                  )
                : const SizedBox(),
            Text(
              buttonText,
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
