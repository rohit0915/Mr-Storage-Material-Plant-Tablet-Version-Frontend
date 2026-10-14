import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../controller/delivery_details_controller.dart';

class RescheduleDeliveryDialog extends StatefulWidget {
  final String? deliveryId;
  const RescheduleDeliveryDialog({super.key, this.deliveryId});

  @override
  State<RescheduleDeliveryDialog> createState() => _RescheduleDeliveryDialogState();
}

class _RescheduleDeliveryDialogState extends State<RescheduleDeliveryDialog> {
  final controller = Get.find<DeliveryDetailsController>();

  final notesController = TextEditingController();
  DateTime? selectedDate;
  TimeOfDay? timeStart;
  TimeOfDay? timeEnd;
  String? selectedReason;
  String localError = '';

  final rescheduleReasons = [
    'Shipper Warehouse Delay',
    'Weather Delay',
    'Carrier Equipment Issue',
    'Site Not Ready',
    'Customer Request',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.deliveryId != null && widget.deliveryId!.trim().isNotEmpty) {
      if (controller.rawDeliveryId.isEmpty) {
        controller.rawDeliveryId.value = widget.deliveryId!.trim();
      }
    }
    final raw = controller.rawDeliveryData;
    if (raw['deliveryDate'] != null) {
      selectedDate = DateTime.tryParse(raw['deliveryDate'].toString());
    }
    notesController.text = raw['additionalNotes']?.toString() ?? '';
  }

  @override
  void dispose() {
    notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6366F1),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => selectedDate = picked);
    }
  }

  Future<void> _selectTime(BuildContext context, bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (isStart ? timeStart : timeEnd) ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          timeStart = picked;
        } else {
          timeEnd = picked;
        }
      });
    }
  }

  String _formatDateStr(DateTime? dt) {
    if (dt == null) return 'dd/mm/yyyy';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  String _formatTimeOfDay(TimeOfDay? time) {
    if (time == null) return '--:-- --';
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Container(
        width: 560,
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.inventory_2_outlined,
                      color: Color(0xFFF59E0B),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Reschedule Delivery',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          "Specify what's being delivered and when",
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: Get.back,
                    icon: const Icon(Icons.close, color: AppColors.textSecondary),
                    splashRadius: 20,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: 20),

              // 1. New Delivery Date *
              _buildLabel('New Delivery Date *'),
              InkWell(
                onTap: () => _selectDate(context),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.inputBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          selectedDate == null
                              ? 'dd/mm/yyyy'
                              : _formatDateStr(selectedDate),
                          style: TextStyle(
                            fontSize: 14,
                            color: selectedDate == null
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. Time Window Start * & End *
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('Time Window Start *'),
                        InkWell(
                          onTap: () => _selectTime(context, true),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.inputBorder),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _formatTimeOfDay(timeStart),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: timeStart == null
                                          ? AppColors.textSecondary
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('Time Window End *'),
                        InkWell(
                          onTap: () => _selectTime(context, false),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.inputBorder),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _formatTimeOfDay(timeEnd),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: timeEnd == null
                                          ? AppColors.textSecondary
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 3. Reschedule Reason *
              _buildLabel('Reschedule Reason *'),
              DropdownButtonFormField<String>(
                initialValue: selectedReason,
                decoration: _inputDecoration(hintText: 'Select Reschedule Reason'),
                items: rescheduleReasons
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (val) => setState(() => selectedReason = val),
              ),
              const SizedBox(height: 16),

              // 4. Additional Notes
              _buildLabel('Additional Notes'),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: _inputDecoration(
                  hintText: 'Steel shipment delayed at Shipper warehouse.',
                ),
              ),
              const SizedBox(height: 20),

              // Error messages
              if (localError.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    localError,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                ),
              Obx(() {
                if (controller.saveError.value.isNotEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      controller.saveError.value,
                      style: const TextStyle(color: Colors.red, fontSize: 13),
                    ),
                  );
                }
                return const SizedBox.shrink();
              }),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: Get.back,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.inputBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Obx(() {
                    final isSaving = controller.isSaving.value;
                    return ElevatedButton(
                      onPressed: isSaving ? null : _submitForm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Reschedule Now',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    );
                  }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (selectedDate == null) {
      setState(() => localError = 'Please select a new delivery date.');
      return;
    }
    if (selectedReason == null || selectedReason!.isEmpty) {
      setState(() => localError = 'Please select a reschedule reason.');
      return;
    }

    setState(() => localError = '');

    final dateStr =
        '${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}';
    final startStr = timeStart != null ? _formatTimeOfDay(timeStart) : '';
    final endStr = timeEnd != null ? _formatTimeOfDay(timeEnd) : '';
    final timeWin = (startStr.isNotEmpty && endStr.isNotEmpty)
        ? '$startStr - $endStr'
        : startStr;

    final isoDate = selectedDate!.toIso8601String();
    final body = <String, dynamic>{
      'deliveryDate': isoDate,
      'scheduledDeliveryDate': isoDate,
      'targetDeliveryDate': isoDate,
      'date': dateStr,
      'timeWindowStart': startStr,
      'timeWindowEnd': endStr,
      'timeWindow': timeWin,
      'deliveryTime': timeWin,
      'rescheduleReason': selectedReason,
      'reason': selectedReason,
      'additionalNotes': notesController.text.trim(),
      'specialNotes': notesController.text.trim(),
      'notes': notesController.text.trim(),
      'status': 'Rescheduled',
    };

    final saved = await controller.saveDetails(body, reschedule: true);
    if (saved && mounted) {
      Get.back();
      CommonSnackbar.showSuccess(
        title: 'Delivery Rescheduled',
        message: 'The delivery has been successfully rescheduled.',
      );
    }
  }

  Widget _buildLabel(String text) {
    final isRequired = text.endsWith('*');
    final labelText = isRequired ? text.substring(0, text.length - 1).trim() : text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: labelText,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          children: [
            if (isRequired)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    String hintText = '',
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      prefixIcon: prefixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
      ),
    );
  }
}
