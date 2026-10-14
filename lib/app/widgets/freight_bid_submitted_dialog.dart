import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../utils/app_colors.dart';
import '../../modules/freight_loads/controller/freight_loads_controller.dart';

class FreightBidSubmittedDialog extends StatelessWidget {
  final String carrierName;
  final dynamic quotedAmount;
  final String deliveryNumber;
  final String projectName;
  final String? deliveryId;
  final String? bidId;
  final String? leadId;

  const FreightBidSubmittedDialog({
    super.key,
    required this.carrierName,
    required this.quotedAmount,
    required this.deliveryNumber,
    required this.projectName,
    this.deliveryId,
    this.bidId,
    this.leadId,
  });

  static void show({
    required String carrierName,
    required dynamic quotedAmount,
    required String deliveryNumber,
    required String projectName,
    String? deliveryId,
    String? bidId,
    String? leadId,
  }) {
    if (Get.isDialogOpen == true) {
      Get.back();
    }
    Get.dialog(
      PopScope(
        canPop: true,
        child: FreightBidSubmittedDialog(
          carrierName: carrierName,
          quotedAmount: quotedAmount,
          deliveryNumber: deliveryNumber,
          projectName: projectName,
          deliveryId: deliveryId,
          bidId: bidId,
          leadId: leadId,
        ),
      ),
      barrierDismissible: true,
    );
  }

  static String formatAmount(dynamic value) {
    if (value == null) return '—';
    final str = value.toString().trim();
    if (str.isEmpty || str == '-') return '—';
    final clean = str.replaceAll(RegExp(r'[^\d.]'), '');
    final numVal = num.tryParse(clean);
    if (numVal == null) {
      return str.startsWith(r'$') ? str : '\$$str';
    }
    final formatted = numVal
        .toStringAsFixed(numVal % 1 == 0 ? 0 : 2)
        .replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => ',',
        );
    return '\$$formatted';
  }

  void _navigateToDetails() {
    Get.back();
    final id = (deliveryId != null && deliveryId!.isNotEmpty)
        ? deliveryId!
        : (deliveryNumber.isNotEmpty ? deliveryNumber : '');

    if (id.isNotEmpty) {
      if (Get.isRegistered<FreightLoadsController>()) {
        final controller = Get.find<FreightLoadsController>();
        controller.initDetails(id);
        if (Get.currentRoute == AppRoutes.freightRequestDetails) {
          controller.loadCarrierBidsData(id);
          return;
        }
      }
      Get.toNamed(
        AppRoutes.freightRequestDetails,
        parameters: {'id': id},
      );
    } else {
      Get.toNamed(AppRoutes.freightLoads);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = projectName.trim().isNotEmpty ? projectName.trim() : 'Freight Delivery';
    final displayAmount = formatAmount(quotedAmount);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      elevation: 8,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        width: 440,
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row: Icon, Title & Subtitle, Dismiss Button
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.local_shipping_outlined,
                      color: Color(0xFF2563EB),
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'New Freight Bid Submitted',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'A carrier has submitted a new bid for a delivery',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary, size: 20),
                  onPressed: () => Get.back(),
                  splashRadius: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Dismiss',
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Inner Info Card matching web UI
            InkWell(
              onTap: _navigateToDetails,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PROJECT NAME',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Column: Carrier & Delivery Number
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Carrier',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                carrierName.trim().isNotEmpty ? carrierName.trim() : '—',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Delivery Number',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                deliveryNumber.trim().isNotEmpty ? deliveryNumber.trim() : '—',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Right Column: Quoted Amount
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Quoted Amount',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                displayAmount,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons: Dismiss & View Bid
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Get.back(),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF64748B),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: const Text('Dismiss'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _navigateToDetails,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 12,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('View Bid'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
