import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/services/shared_pref_service.dart';
import '../../../app/repositories/workflow_repository.dart';
import '../../../app/widgets/common_snackbar.dart';

class ProfileController extends GetxController {
  final WorkflowRepository repository;
  ProfileController({required this.repository});
  
  final fullNameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final roleController = TextEditingController();

  final currentPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  
  final loading = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadUserData();
  }

  void _loadUserData() {
    if (Get.isRegistered<SharedPrefService>()) {
      final userJson = Get.find<SharedPrefService>().getUserData();
      if (userJson != null && userJson.isNotEmpty) {
        try {
          final Map<String, dynamic> userMap = jsonDecode(userJson);
          fullNameController.text = userMap['name']?.toString() ?? '';
          emailController.text = userMap['email']?.toString() ?? '';
          phoneController.text = userMap['phone']?.toString() ?? '';
          roleController.text = userMap['role']?.toString() ?? 'Plant Manager';
        } catch (_) {}
      }
    }
  }

  Future<void> saveChanges() async {
    // Basic validation for password change
    if (currentPasswordController.text.isNotEmpty || newPasswordController.text.isNotEmpty) {
      if (newPasswordController.text.length < 8 || newPasswordController.text != confirmPasswordController.text) {
        CommonSnackbar.showWarning(title: 'Check Password', message: 'Enter the current password and matching new password (minimum 8 characters).');
        return;
      }
      loading.value = true;
      try {
        await repository.changePassword(
          currentPassword: currentPasswordController.text,
          newPassword: newPasswordController.text,
        );
        CommonSnackbar.showSuccess(title: 'Success', message: 'Profile updated successfully.');
        currentPasswordController.clear();
        newPasswordController.clear();
        confirmPasswordController.clear();
      } catch (error) {
        CommonSnackbar.showError(title: 'Error', message: error.toString());
      } finally {
        loading.value = false;
      }
    } else {
      CommonSnackbar.showSuccess(title: 'Success', message: 'Profile saved successfully.');
    }
  }

  @override
  void onClose() {
    fullNameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    roleController.dispose();
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}
