import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../app/utils/app_colors.dart';

class FreightFilterDialog extends StatefulWidget {
  final ValueChanged<String?>? onApplyStatus;
  final Function(
    String? status,
    String? project,
    String? customer,
    String? carrier,
    DateTime? month,
  )?
  onApplyFilters;
  final List<String> statuses;
  final List<String> projects;
  final List<String> customers;
  final List<String> carriers;
  final String? initialStatus;
  final String? initialProject;
  final String? initialCustomer;
  final String? initialCarrier;
  final DateTime? initialMonth;

  const FreightFilterDialog({
    super.key,
    this.onApplyStatus,
    this.onApplyFilters,
    this.statuses = const [],
    this.projects = const [],
    this.customers = const [],
    this.carriers = const [],
    this.initialStatus,
    this.initialProject,
    this.initialCustomer,
    this.initialCarrier,
    this.initialMonth,
  });

  @override
  State<FreightFilterDialog> createState() => _FreightFilterDialogState();
}

class _FreightFilterDialogState extends State<FreightFilterDialog> {
  String? selectedStatus;
  String? selectedProject;
  String? selectedCustomer;
  String? selectedCarrier;
  late DateTime selectedMonth;

  @override
  void initState() {
    super.initState();
    selectedStatus = widget.initialStatus;
    selectedProject = widget.initialProject;
    selectedCustomer = widget.initialCustomer;
    selectedCarrier = widget.initialCarrier;
    selectedMonth = widget.initialMonth ?? DateTime.now();
  }

  void _previousMonth() {
    setState(() {
      selectedMonth = DateTime(selectedMonth.year, selectedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      selectedMonth = DateTime(selectedMonth.year, selectedMonth.month + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Filters',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: _previousMonth,
                  icon: const Icon(
                    Icons.chevron_left,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  DateFormat('MMMM yyyy').format(selectedMonth),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 16),
                IconButton(
                  onPressed: _nextMonth,
                  icon: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildDropdown(
                    label: 'Project',
                    value: selectedProject,
                    items: ['All Projects', ...widget.projects.toSet()],
                    onChanged: (val) => setState(
                      () =>
                          selectedProject = val == 'All Projects' ? null : val,
                    ),
                    hint: 'All Projects',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildDropdown(
                    label: 'Customer',
                    value: selectedCustomer,
                    items: ['All Customers', ...widget.customers.toSet()],
                    onChanged: (val) => setState(
                      () => selectedCustomer = val == 'All Customers'
                          ? null
                          : val,
                    ),
                    hint: 'All Customers',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildDropdown(
                    label: 'Carrier',
                    value: selectedCarrier,
                    items: ['All Carriers', ...widget.carriers.toSet()],
                    onChanged: (val) => setState(
                      () =>
                          selectedCarrier = val == 'All Carriers' ? null : val,
                    ),
                    hint: 'All Carriers',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildDropdown(
                    label: 'Status',
                    value: selectedStatus,
                    items: ['All Statuses', ...widget.statuses.toSet()],
                    onChanged: (val) => setState(
                      () => selectedStatus = val == 'All Statuses' ? null : val,
                    ),
                    hint: 'All Statuses',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Get.back(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () {
                    widget.onApplyStatus?.call(selectedStatus);
                    widget.onApplyFilters?.call(
                      selectedStatus,
                      selectedProject,
                      selectedCustomer,
                      selectedCarrier,
                      selectedMonth,
                    );
                    Get.back();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Apply Filters',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
    required String hint,
  }) {
    // Ensure the value exists in the list to prevent errors
    final currentValue = (value != null && items.contains(value))
        ? value
        : hint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.inputBorder),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: currentValue,
              icon: const Icon(
                Icons.keyboard_arrow_down,
                color: AppColors.textSecondary,
                size: 20,
              ),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              onChanged: onChanged,
              items: items.map((item) {
                return DropdownMenuItem(value: item, child: Text(item));
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}
