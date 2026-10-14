import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/routes/app_routes.dart';
import '../../freight_loads/binding/freight_loads_binding.dart';
import '../../freight_loads/controller/freight_loads_controller.dart';

class FreightRequestSentSuccessDialog extends StatelessWidget {
  final int carrierCount;
  final String deliveryId;
  final String? projectName;
  final String? vendorName;
  final VoidCallback? onViewQuotations;

  const FreightRequestSentSuccessDialog({
    super.key,
    required this.carrierCount,
    required this.deliveryId,
    this.projectName,
    this.vendorName,
    this.onViewQuotations,
  });

  static void show({
    required int carrierCount,
    required String deliveryId,
    String? projectName,
    String? vendorName,
    VoidCallback? onViewQuotations,
  }) {
    if (Get.isDialogOpen == true) {
      Get.back();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.dialog(
        PopScope(
          canPop: true,
          child: FreightRequestSentSuccessDialog(
            carrierCount: carrierCount,
            deliveryId: deliveryId,
            projectName: projectName,
            vendorName: vendorName,
            onViewQuotations: onViewQuotations,
          ),
        ),
        barrierDismissible: true,
      );
    });
  }

  void _navigateToDetails() {
    if (Get.isDialogOpen == true) {
      Get.back();
    }
    if (onViewQuotations != null) {
      onViewQuotations!();
      return;
    }

    final id = deliveryId.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (id.isNotEmpty) {
          if (!Get.isRegistered<FreightLoadsController>()) {
            FreightLoadsBinding().dependencies();
          }
          final freightController = Get.find<FreightLoadsController>();
          freightController.initDetails(id);

          Get.offNamed(
            AppRoutes.freightRequestDetails,
            parameters: {
              'id': id,
              'fromWorkflow': 'true',
              if (projectName?.isNotEmpty == true) 'project': projectName!,
              if (vendorName?.isNotEmpty == true) 'vendorName': vendorName!,
            },
          );
        } else {
          Get.offNamed(AppRoutes.freightLoads);
        }
      } catch (_) {
        Get.offNamed(AppRoutes.freightLoads);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final titleText = 'Freight request sent to $carrierCount Carriers';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      elevation: 10,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        width: 460,
        padding: const EdgeInsets.fromLTRB(32, 36, 32, 36),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Title matching Screenshot 3
            Text(
              titleText,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 28),

            // 3D Green Checkmark Icon matching Screenshot 3
            Image.asset(
              'assets/icons/ic_successfully.png',
              width: 95,
              height: 95,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 95,
                height: 95,
                decoration: const BoxDecoration(
                  color: Color(0xFF22C55E),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, size: 55, color: Colors.white),
              ),
            ),
            const SizedBox(height: 28),

            // "View Carriers Quotations" Action Button matching Screenshot 3
            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: _navigateToDetails,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 12,
                  ),
                ),
                child: const Text(
                  'View Carriers Quotations',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
