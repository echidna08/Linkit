import 'package:flutter/material.dart';

/// iOS 스타일 스낵바 표시
void showIOSSnackBar(
  BuildContext context,
  String message, {
  Duration duration = const Duration(seconds: 2),
  IconData? icon,
}) {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              color: isDark ? Colors.white : Colors.black87,
              size: 20,
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Text(
              message,
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark
          ? const Color(0xFF2C2C2E).withOpacity(0.95)
          : const Color(0xFFF2F2F7).withOpacity(0.95),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      duration: duration,
      elevation: 0,
    ),
  );
}
