import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/utils/app_colors.dart';
import '../controller/projects_controller.dart';

class ProjectsToolbar extends GetView<ProjectsController> {
  const ProjectsToolbar({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Left action buttons (Import CSV, Export Data)
                  Row(
                    children: [
                      _buildActionButton(
                        icon: Icons.north,
                        label: 'Import CSV',
                        onTap: controller.importCsv,
                      ),
                      const SizedBox(width: 8),
                      _buildActionButton(
                        icon: Icons.south,
                        label: 'Export Data',
                        onTap: controller.exportProjectsData,
                      ),
                    ],
                  ),
          // Right filter dropdowns (Matching Web UI: Select Customer, Building types, All Lifecycle Statuses)
          Obx(() {
            final custVal = controller.selectedCustomerFilter.value;
            final isCustActive = custVal != 'Select Customer' && custVal != 'All';

            final bTypeVal = controller.selectedBuildingTypeFilter.value;
            final isBTypeActive = bTypeVal != 'All Building Types' &&
                bTypeVal != 'All' &&
                bTypeVal.isNotEmpty;

            final statVal = controller.selectedStatusFilter.value;
            final isStatActive = statVal != 'All Lifecycle Status' &&
                statVal != 'All' &&
                statVal != 'Select Status';

            return Row(
              children: [
                _buildFilterDropdownMenu(
                  label: custVal,
                  options: controller.customerOptions,
                  icon: Icons.person_outline_rounded,
                  isActive: isCustActive,
                  onSelected: controller.onSelectCustomerFilter,
                ),
                const SizedBox(width: 8),
                _buildFilterDropdownMenu(
                  label: bTypeVal,
                  options: controller.buildingTypeOptions,
                  icon: Icons.apartment_rounded,
                  isActive: isBTypeActive,
                  onSelected: controller.onSelectBuildingTypeFilter,
                ),
                const SizedBox(width: 8),
                _buildFilterDropdownMenu(
                  label: statVal,
                  options: controller.statusOptions,
                  icon: Icons.flag_outlined,
                  isActive: isStatActive,
                  onSelected: controller.onSelectStatusFilter,
                ),
                if (controller.hasActiveFilters) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: controller.resetFilters,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.close_rounded, size: 14, color: Colors.red),
                          SizedBox(width: 4),
                          Text(
                            'Clear',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            );
          }),
        ],
      ),
    ),
  );
},
),
);
}

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.inputBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterDropdownMenu({
    required String label,
    required List<String> options,
    required IconData icon,
    required bool isActive,
    required ValueChanged<String> onSelected,
  }) {
    return PopupMenuButton<String>(
      offset: const Offset(0, 42),
      elevation: 6,
      constraints: const BoxConstraints(maxHeight: 320, minWidth: 200),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white,
      onSelected: onSelected,
      itemBuilder: (context) {
        return options.map((option) {
          final isSelected = label == option;
          return PopupMenuItem<String>(
            value: option,
            height: 40,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    option,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                ),
                if (isSelected)
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
              ],
            ),
          );
        }).toList();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? AppColors.primary : AppColors.inputBorder,
            width: isActive ? 1.2 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isActive ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: isActive ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: isActive ? AppColors.primary : AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
