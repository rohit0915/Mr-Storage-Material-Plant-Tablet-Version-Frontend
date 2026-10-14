import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/utils/app_logger.dart';
import '../../../app/widgets/common_pagination.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../model/projects_model.dart';
import '../controller/projects_controller.dart';

class ProjectsDataTable extends StatelessWidget {
  final List<ProjectItemModel> items;
  final bool selectAll;
  final ValueChanged<bool?> onSelectAll;
  final ValueChanged<int> onSelectRow;
  final int currentPage;
  final int totalPages;
  final int rowsPerPage;
  final ValueChanged<int>? onPageChanged;
  final ValueChanged<int>? onRowsPerPageChanged;

  const ProjectsDataTable({
    super.key,
    required this.items,
    required this.selectAll,
    required this.onSelectAll,
    required this.onSelectRow,
    this.currentPage = 1,
    this.totalPages = 1,
    this.rowsPerPage = 10,
    this.onPageChanged,
    this.onRowsPerPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.inputBorder),
        ),
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: 1100,
                child: Column(
                  children: [
                    // Table Header
                    Container(
                      decoration: const BoxDecoration(
                        color: AppColors.inputBackground,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                        border: Border(bottom: BorderSide(color: AppColors.divider)),
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            _buildGridTh(
                              width: 50,
                              child: Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Checkbox(
                                    value: selectAll,
                                    onChanged: onSelectAll,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                    activeColor: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                            _buildGridTh(
                              width: 220,
                              child: const Text(
                                'PROJECT NAME',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            _buildGridTh(
                              width: 200,
                              child: const Text(
                                'CUSTOMER',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            _buildGridTh(
                              width: 110,
                              child: const Text(
                                'BUILDINGS',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            _buildGridTh(
                              width: 180,
                              child: const Text(
                                'STATUS',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            _buildGridTh(
                              width: 140,
                              child: const Text(
                                'PROJECT VALUE',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            _buildGridTh(
                              width: 110,
                              child: const Text(
                                'CHAT',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            _buildGridTh(
                              width: 90,
                              isLast: true,
                              child: const Text(
                                'ACTIONS',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Table Rows
                    ...List.generate(items.length, (index) {
                      final row = items[index];
                      return Container(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: index == items.length - 1 ? Colors.transparent : AppColors.divider,
                            ),
                          ),
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            children: [
                              // Select Checkbox
                              _buildGridTd(
                                width: 50,
                                child: Center(
                                  child: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Checkbox(
                                      value: row.isSelected,
                                      onChanged: (_) => onSelectRow(index),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                      activeColor: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                              // Project Name
                              _buildGridTd(
                                width: 220,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      row.projectName,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      row.projectSubtitle,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Customer
                              _buildGridTd(
                                width: 200,
                                child: GestureDetector(
                                  onTap: () => Get.toNamed(AppRoutes.customerInfo),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 12,
                                        backgroundColor: const Color(0xFFDBEAFE),
                                        child: Text(
                                          row.customerAvatarInitial,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1D4ED8),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          row.customerName,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Buildings
                              _buildGridTd(
                                width: 110,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    row.buildingsCount,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                              // Status Badge
                              _buildGridTd(
                                width: 180,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: _buildStatusBadge(row.status, row.statusType),
                                ),
                              ),
                              // Project Value
                              _buildGridTd(
                                width: 140,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    row.projectValue,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                              // Chat
                              _buildGridTd(
                                width: 110,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: InkWell(
                                    onTap: () {
                                      AppLogger.info(
                                        '[DirectChat:Step 1] ProjectsDataTable Chat button tapped -> '
                                        'Customer: "${row.customerName}", '
                                        'CustomerId: "${row.customerId}", '
                                        'Project: "${row.projectName}"',
                                      );
                                      if (row.customerId.isEmpty) {
                                        CommonSnackbar.showWarning(
                                          title: 'Customer Chat',
                                          message:
                                              'Customer ID is not available for this project.',
                                        );
                                        return;
                                      }
                                      final params = <String, String>{
                                        'name': row.customerName,
                                        'projectName': row.projectName,
                                        'type': 'customer_direct',
                                        'id': row.customerId,
                                        'customerId': row.customerId,
                                      };
                                      AppLogger.info(
                                        '[DirectChat:Step 1] Navigating to ${AppRoutes.chat} with params: $params',
                                      );
                                      Get.toNamed(
                                        AppRoutes.chat,
                                        parameters: params,
                                        arguments: Map<String, dynamic>.from(params),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(16),
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(16),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: const [
                                              Icon(Icons.chat_bubble_outline, size: 14, color: AppColors.primary),
                                              SizedBox(width: 4),
                                              Text(
                                                'Chat',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (row.chatCount != '0' && row.chatCount.isNotEmpty)
                                          Positioned(
                                            top: -4,
                                            right: -4,
                                            child: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: const BoxDecoration(
                                                color: AppColors.error,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Text(
                                                row.chatCount,
                                                style: const TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // Actions
                              _buildGridTd(
                                width: 90,
                                isLast: true,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: GestureDetector(
                                    onTap: () async {
                                      await Get.toNamed(AppRoutes.projectDetails, parameters: {'id': row.id});
                                      if (Get.isRegistered<ProjectsController>()) {
                                        Get.find<ProjectsController>().loadProjectsData();
                                      }
                                    },
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: AppColors.inputBorder),
                                      ),
                                      child: const Icon(Icons.visibility_outlined, color: Color(0xFF64748B), size: 16),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            // Pagination Bar Footer
            CommonPaginationFooter(
              currentPage: currentPage,
              totalPages: totalPages,
              rowsPerPage: rowsPerPage,
              onPageChanged: onPageChanged,
              onRowsPerPageChanged: onRowsPerPageChanged,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGridTh({required double width, required Widget child, bool isLast = false}) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(right: BorderSide(color: AppColors.divider, width: 1)),
      ),
      child: child,
    );
  }

  Widget _buildGridTd({required double width, required Widget child, bool isLast = false}) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(right: BorderSide(color: AppColors.divider, width: 1)),
      ),
      child: child,
    );
  }

  Widget _buildStatusBadge(String text, ProjectStatusType type) {
    Color bg = const Color(0xFFF1F5F9);
    Color fg = const Color(0xFF475569);

    final lower = text.toLowerCase();
    if (lower.contains('drawings received') || lower.contains('drawings_received')) {
      bg = const Color(0xFFF3E8FF);
      fg = const Color(0xFF7E22CE);
    } else if (lower.contains('released to plant') || lower.contains('released_to_plant')) {
      bg = const Color(0xFFE0F2FE);
      fg = const Color(0xFF0284C7);
    } else if (lower.contains('converted to po') || lower.contains('converted_to_po')) {
      bg = const Color(0xFFF1F5F9);
      fg = const Color(0xFF475569);
    } else if (lower.contains('rejected') || lower.contains('canceled')) {
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFFDC2626);
    } else if (lower.contains('approved') || lower.contains('completed')) {
      bg = AppColors.badgeGreenBg;
      fg = AppColors.badgeGreenText;
    } else if (lower.contains('ready')) {
      bg = AppColors.badgeYellowBg;
      fg = AppColors.badgeYellowText;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: fg,
        ),
      ),
    );
  }
}
