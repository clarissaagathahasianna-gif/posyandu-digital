import 'package:flutter/material.dart';

/// Utilitas terpusat agar tampilan Snackbar konsisten dan tidak bertumpuk.
class SnackbarHelper {
  static void _show(
    BuildContext context, {
    required String message,
    required Color backgroundColor,
    IconData? icon,
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 3),
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(message, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: backgroundColor,
        duration: duration,
        action: action,
      ),
    );
  }

  static void showSuccess(BuildContext context, String message) => _show(
    context,
    message: message,
    icon: Icons.check_circle_outline,
    backgroundColor: const Color(0xFF0F766E),
  );

  static void showInfo(BuildContext context, String message) => _show(
    context,
    message: message,
    icon: Icons.info_outline,
    backgroundColor: const Color(0xFF334155),
  );

  static void showError(BuildContext context, String message) => _show(
    context,
    message: message,
    icon: Icons.error_outline,
    backgroundColor: const Color(0xFFB91C1C),
  );

  static void showUndo(
    BuildContext context, {
    required String message,
    required VoidCallback onUndo,
  }) => _show(
    context,
    message: message,
    icon: Icons.delete_outline,
    backgroundColor: const Color(0xFF1E293B),
    duration: const Duration(seconds: 4),
    action: SnackBarAction(
      label: 'UNDO',
      textColor: const Color(0xFF5EEAD4),
      onPressed: onUndo,
    ),
  );
}
