import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

/// App-wide Toast Notification helper.
/// All notifications have been explicitly disabled as per user request.
class CommonSnackbar {
  CommonSnackbar._();

  static const ToastificationStyle defaultStyle = ToastificationStyle.flatColored;
  static const Alignment defaultAlignment = Alignment.topRight;

  static void showSuccess({
    required String message,
    String title = 'Success',
    Duration duration = const Duration(seconds: 4),
    ToastificationStyle style = defaultStyle,
    Alignment alignment = defaultAlignment,
  }) {
    // Disabled
  }

  static void showError({
    required String message,
    String title = 'Error',
    Duration duration = const Duration(seconds: 4),
    ToastificationStyle style = defaultStyle,
    Alignment alignment = defaultAlignment,
  }) {
    // Disabled
  }

  static void showInfo({
    required String message,
    String title = 'Information',
    Duration duration = const Duration(seconds: 4),
    ToastificationStyle style = defaultStyle,
    Alignment alignment = defaultAlignment,
  }) {
    // Disabled
  }

  static void showWarning({
    required String message,
    String title = 'Warning',
    Duration duration = const Duration(seconds: 4),
    ToastificationStyle style = defaultStyle,
    Alignment alignment = defaultAlignment,
  }) {
    // Disabled
  }

  static void show({
    required String title,
    String? message,
    ToastificationType type = ToastificationType.info,
    ToastificationStyle style = defaultStyle,
    Alignment alignment = defaultAlignment,
    Duration duration = const Duration(seconds: 4),
  }) {
    // Disabled
  }
}
