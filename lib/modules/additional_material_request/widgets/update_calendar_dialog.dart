import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/additional_material_request_controller.dart';
import '../model/additional_material_request_model.dart';

class UpdateCalendarDialog extends StatefulWidget {
  final MismatchOrderItemModel order;

  const UpdateCalendarDialog({super.key, required this.order});

  @override
  State<UpdateCalendarDialog> createState() => _UpdateCalendarDialogState();
}

class _UpdateCalendarDialogState extends State<UpdateCalendarDialog> {
  final controller = Get.find<AdditionalMaterialRequestController>();

  DateTime? selectedDate;
  String? selectedVendor = 'Steel Material Pvt';
  String? selectedFreight = 'Material Delivery Pvt';
  final TextEditingController notesController = TextEditingController();

  final List<String> vendors = [
    'Steel Material Pvt',
    'ABC Steel Ltd',
    'Apex Metal Works',
    'Tata Steel Plant',
    'Industrial Metals Co',
  ];

  final List<String> freights = [
    'Material Delivery Pvt',
    'Swift Logistics',
    'Express Freight Line',
    'Eagle Transport Co',
    'National Freight Services',
  ];

  @override
  void initState() {
    super.initState();
    // Default to tomorrow or next week
    selectedDate = DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2563EB),
              onPrimary: Colors.white,
              onSurface: Color(0xFF1E293B),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'DD/MM/YYYY';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        width: 520,
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row: Title & Close Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Update Calendar',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.close, size: 20, color: Color(0xFF64748B)),
                    splashRadius: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 1. Select Delivery Date
              const Text(
                'Select Delivery Date',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 18, color: Color(0xFF1E293B)),
                      const SizedBox(width: 12),
                      Text(
                        _formatDate(selectedDate),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selectedDate != null
                              ? FontWeight.w500
                              : FontWeight.normal,
                          color: selectedDate != null
                              ? const Color(0xFF1E293B)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 2. Select Vendor
              const Text(
                'Select Vendor',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedVendor,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down,
                        color: Color(0xFF1E293B), size: 20),
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF1E293B)),
                    onChanged: (val) {
                      if (val != null) setState(() => selectedVendor = val);
                    },
                    items: vendors.map((v) {
                      return DropdownMenuItem(value: v, child: Text(v));
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 3. Select Freight
              const Text(
                'Select Freight',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedFreight,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down,
                        color: Color(0xFF1E293B), size: 20),
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF1E293B)),
                    onChanged: (val) {
                      if (val != null) setState(() => selectedFreight = val);
                    },
                    items: freights.map((f) {
                      return DropdownMenuItem(value: f, child: Text(f));
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 4. Notes
              const Text(
                'Notes',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: TextField(
                  controller: notesController,
                  maxLines: 4,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B)),
                  decoration: const InputDecoration(
                    hintText: 'Description',
                    hintStyle: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                    contentPadding: EdgeInsets.all(12),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 5. Submit Button
              Align(
                alignment: Alignment.centerRight,
                child: Obx(() {
                  final isBusy = controller.isUpdatingStatus.value;
                  return ElevatedButton(
                    onPressed: isBusy
                        ? null
                        : () {
                            controller.submitUpdateCalendar(
                              mismatchId: widget.order.mismatchId.isNotEmpty
                                  ? widget.order.mismatchId
                                  : widget.order.mismatchOrderId,
                              deliveryDate: _formatDate(selectedDate),
                              vendor: selectedVendor ?? '',
                              freight: selectedFreight ?? '',
                              notes: notesController.text.trim(),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                    child: isBusy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Update Calendar',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
