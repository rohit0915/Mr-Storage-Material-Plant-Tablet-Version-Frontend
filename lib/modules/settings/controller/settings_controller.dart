import 'package:get/get.dart';
import '../../../app/widgets/common_snackbar.dart';

class SettingsController extends GetxController {
  final twoFactorAuth = true.obs;
  final emailNotifications = true.obs;
  final smsNotifications = false.obs;
  
  final dashboardNotifications = true.obs;
  final weeklyEmailReports = true.obs;
  final systemAlerts = true.obs;
  final loginAlertsMail = false.obs;

  final loading = false.obs;

  Future<void> saveSettings() async {
    loading.value = true;
    await Future.delayed(const Duration(seconds: 1)); // Mock API delay
    loading.value = false;
    CommonSnackbar.showSuccess(title: 'Success', message: 'Settings saved successfully.');
  }
}
