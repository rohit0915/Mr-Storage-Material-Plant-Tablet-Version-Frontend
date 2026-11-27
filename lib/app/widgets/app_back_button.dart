import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AppBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;

  const AppBackButton({
    super.key,
    this.onPressed,
    this.label = 'Back',
  });

  /// Check whether the back button should be shown.
  /// If navigation originated from drawer or the navigator cannot pop, returns false.
  static bool shouldShow(BuildContext context) {
    if (!Navigator.canPop(context)) return false;
    final args = Get.arguments;
    if (args is Map && args['fromDrawer'] == true) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (!shouldShow(context)) {
      return const SizedBox.shrink();
    }

    return ElevatedButton.icon(
      onPressed: onPressed ?? () => Get.back(),
      icon: const Icon(Icons.arrow_back, size: 16, color: Colors.white),
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF2563EB),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
    );
  }
}
