import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/utils/app_colors.dart';
import '../controller/delivery_details_controller.dart';

class SendBidsDialog extends StatefulWidget {
  const SendBidsDialog({super.key});

  @override
  State<SendBidsDialog> createState() => _SendBidsDialogState();
}

class _SendBidsDialogState extends State<SendBidsDialog> {
  final controller = Get.find<DeliveryDetailsController>();
  bool _isLoadingCarriers = true;

  @override
  void initState() {
    super.initState();
    _loadCarriers();
  }

  Future<void> _loadCarriers() async {
    setState(() => _isLoadingCarriers = true);
    await controller.loadCarrierOptions();
    if (mounted) {
      setState(() {
        _isLoadingCarriers = false;
        // Select all active carriers by default for convenience
        controller.selectedCarrierIds.assignAll(
          controller.carrierOptions
              .map((c) => (c['_id'] ?? c['id'] ?? '').toString())
              .where((id) => id.isNotEmpty),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        width: 540,
        constraints: const BoxConstraints(maxHeight: 620),
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    color: Color(0xFF0F766E),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Send Freight Bids',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Request competitive bids for ${controller.delivery.deliveryId}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Get.back(),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  splashRadius: 20,
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Divider(height: 1, color: AppColors.divider),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Select Freight Carriers',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Obx(() {
                  final allSelected = controller.carrierOptions.isNotEmpty &&
                      controller.selectedCarrierIds.length ==
                          controller.carrierOptions.length;
                  return TextButton(
                    onPressed: controller.carrierOptions.isEmpty
                        ? null
                        : () {
                            if (allSelected) {
                              controller.selectedCarrierIds.clear();
                            } else {
                              controller.selectedCarrierIds.assignAll(
                                controller.carrierOptions
                                    .map((c) => (c['_id'] ?? c['id'] ?? '').toString())
                                    .where((id) => id.isNotEmpty),
                              );
                            }
                          },
                    child: Text(
                      allSelected ? 'Deselect All' : 'Select All',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  );
                }),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: _isLoadingCarriers
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : Obx(() {
                      if (controller.carrierOptions.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.inputBackground,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.inputBorder),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.local_shipping_outlined,
                                  size: 40, color: AppColors.textSecondary),
                              SizedBox(height: 8),
                              Text(
                                'No active carriers found',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Please verify carriers configuration.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: controller.carrierOptions.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final carrier = controller.carrierOptions[index];
                          final id =
                              (carrier['_id'] ?? carrier['id'] ?? '').toString();
                          final name = (carrier['name'] ??
                                  carrier['companyName'] ??
                                  'Carrier #${index + 1}')
                              .toString();
                          final contact = (carrier['contactPerson'] ??
                                  carrier['email'] ??
                                  carrier['phone'] ??
                                  '')
                              .toString();
                          final isSelected =
                              controller.selectedCarrierIds.contains(id);

                          return InkWell(
                            onTap: () {
                              if (isSelected) {
                                controller.selectedCarrierIds.remove(id);
                              } else {
                                controller.selectedCarrierIds.add(id);
                              }
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF0F766E).withValues(alpha: 0.05)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF0F766E)
                                      : AppColors.inputBorder,
                                  width: isSelected ? 1.5 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: isSelected,
                                    activeColor: const Color(0xFF0F766E),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    onChanged: (val) {
                                      if (val == true) {
                                        controller.selectedCarrierIds.add(id);
                                      } else {
                                        controller.selectedCarrierIds.remove(id);
                                      }
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        if (contact.isNotEmpty)
                                          Text(
                                            contact,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    }),
            ),
            const SizedBox(height: 20),
            const Divider(height: 1, color: AppColors.divider),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => Get.back(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.inputBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Obx(() => ElevatedButton.icon(
                      onPressed: controller.isLoading.value
                          ? null
                          : () => controller.sendBids(),
                      icon: controller.isLoading.value
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.send_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                      label: Text(
                        controller.isLoading.value
                            ? 'Sending...'
                            : 'Send Bids (${controller.selectedCarrierIds.length})',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                      ),
                    )),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
