import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/widgets/app_back_button.dart';
import '../../../app/widgets/app_shimmer.dart';
import '../../../app/widgets/common_loader.dart';
import '../../../app/widgets/common_error_widget.dart';
import '../../../app/widgets/common_pagination.dart';
import '../../home/widgets/app_drawer.dart';
import '../../home/widgets/dashboard_app_bar.dart';
import '../binding/shipper_files_binding.dart';
import '../controller/shipper_files_controller.dart';

class ShipperFilesView extends GetView<ShipperFilesController> {
  const ShipperFilesView({super.key});

  @override
  ShipperFilesController get controller {
    if (!Get.isRegistered<ShipperFilesController>()) {
      ShipperFilesBinding().dependencies();
    }
    return super.controller;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            const DashboardAppBar(),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value &&
                    controller.projectsList.isEmpty) {
                  return const CommonLoader();
                }
                if (controller.errorMessage.value.isNotEmpty) {
                  return CommonErrorWidget(
                    message: controller.errorMessage.value,
                    onRetry: controller.loadData,
                  );
                }

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Title & Subtitle Toolbar
                      _buildHeaderToolbar(context),
                      const SizedBox(height: 16),

                      // Search & Filter Bar
                      _buildSearchAndFilterBar(),
                      const SizedBox(height: 16),

                      // Main Projects Data Table Card
                      _buildProjectsTableCard(),
                      const SizedBox(height: 16),

                      // Pagination Footer
                      _buildPaginationFooter(),
                      const SizedBox(height: 32),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderToolbar(BuildContext context) {
    final bool showBack = AppBackButton.shouldShow(context);
    return Row(
      children: [
        if (showBack) ...[
          const AppBackButton(),
          const SizedBox(width: 16),
        ],
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Shipper Files',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Manage vendor shipment files and prepare for validation',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchAndFilterBar() {
    return Row(
      children: [
        // Search Input Box
        Container(
          width: 220,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.inputBorder),
          ),
          child: Row(
            children: [
              Icon(Icons.search, size: 16, color: AppColors.textSecondary),
              SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: controller.searchQuery.value,
                  onChanged: (value) => controller.searchQuery.value = value,
                  decoration: InputDecoration(
                    hintText: 'Search',
                    hintStyle: TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        // Filter Button
        OutlinedButton.icon(
          onPressed: controller.loadData,
          icon: const Icon(
            Icons.refresh,
            size: 14,
            color: AppColors.textSecondary,
          ),
          label: const Text(
            'Refresh',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppColors.inputBorder),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
        ),

        const Spacer(),

        // Select Status Dropdown
        PopupMenuButton<String>(
          onSelected: (val) {
            controller.selectedStatus.value = val;
            controller.currentPage.value = 1;
            controller.loadData(isSearchOrFilter: true);
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'Select Status', child: Text('Select Status')),
            PopupMenuItem(value: 'Completed', child: Text('Completed')),
            PopupMenuItem(value: 'Partial', child: Text('Partial')),
            PopupMenuItem(value: 'None', child: Text('None')),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.inputBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.sort,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Obx(
                  () => Text(
                    controller.selectedStatus.value,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_down,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProjectsTableCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Column(
        children: [
          // Table Header (With Vertical & Horizontal Grid Lines)
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              children: [
                _buildThWidget(
                  SizedBox(
                    width: 32,
                    child: Checkbox(
                      value: controller.projectsList.every(
                        (item) => item.isSelected,
                      ),
                      onChanged: (val) {
                        for (var item in controller.projectsList) {
                          item.isSelected = val ?? false;
                        }
                        controller.projectsList.refresh();
                      },
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  width: 44,
                ),
                _buildTh('Project ID', flex: 3),
                _buildTh('Project Name', flex: 4),
                _buildTh('File Received', flex: 3),
                _buildTh('Total Shippers Files', flex: 3),
                _buildTh('Action', width: 72, isLast: true),
              ],
            ),
          ),

          // Table Data Rows (With Vertical & Horizontal Grid Lines)
          Obx(() {
            if (controller.isTableLoading.value) {
              return _buildTableShimmer();
            }
            if (controller.projectsList.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text(
                    'No projects found.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              );
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: controller.projectsList.length,
              itemBuilder: (context, index) {
                final item = controller.projectsList[index];
                return IntrinsicHeight(
                  child: Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFF1F5F9)),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTdWidget(
                          SizedBox(
                            width: 32,
                            child: Checkbox(
                              value: item.isSelected,
                              onChanged: (val) =>
                                  controller.toggleSelectProject(index, val),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          width: 44,
                        ),
                        _buildTdWidget(
                          Text(
                            item.projectId,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          flex: 3,
                        ),
                        _buildTdWidget(
                          Text(
                            item.projectName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          flex: 4,
                        ),
                        _buildTdWidget(
                          Text(
                            item.fileReceived,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          flex: 3,
                        ),
                        _buildTdWidget(
                          Text(
                            '${item.totalShipperFiles}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          flex: 3,
                        ),
                        // Action Column with Eye Icon Button
                        _buildTdWidget(
                          Center(
                            child: InkWell(
                              onTap: () =>
                                  controller.openProjectShipperFiles(item),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4F46E5),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.remove_red_eye_outlined,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                          width: 72,
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTh(
    String label, {
    int flex = 2,
    double? width,
    bool isLast = false,
  }) {
    return _buildThWidget(
      Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
      flex: flex,
      width: width,
      isLast: isLast,
    );
  }

  Widget _buildThWidget(
    Widget child, {
    int flex = 2,
    double? width,
    bool isLast = false,
  }) {
    final container = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        border: Border(
          right: isLast
              ? BorderSide.none
              : const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.centerLeft,
      child: child,
    );
    if (width != null) return SizedBox(width: width, child: container);
    return Expanded(flex: flex, child: container);
  }

  Widget _buildTdWidget(
    Widget child, {
    int flex = 2,
    double? width,
    bool isLast = false,
  }) {
    final container = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          right: isLast
              ? BorderSide.none
              : const BorderSide(color: Color(0xFFF1F5F9)),
        ),
      ),
      alignment: Alignment.centerLeft,
      child: child,
    );
    if (width != null) return SizedBox(width: width, child: container);
    return Expanded(flex: flex, child: container);
  }

  Widget _buildPaginationFooter() {
    return Obx(
      () => CommonPaginationFooter(
        currentPage: controller.currentPage.value,
        totalPages: controller.projectPages,
        totalEntries: controller.paginationTotal.value,
        rowsPerPage: controller.rowsPerPage.value,
        onPageChanged: controller.changeProjectPage,
        onRowsPerPageChanged: controller.changeProjectRows,
      ),
    );
  }

  Widget _buildTableShimmer() {
    return AppShimmer(
      child: Column(
        children: List.generate(5, (index) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
            ),
            child: Row(
              children: [
                _buildTdWidget(
                  const ShimmerBox(width: 20, height: 20, borderRadius: 4),
                  width: 44,
                ),
                _buildTdWidget(
                  const ShimmerBox(width: 90, height: 16),
                  flex: 3,
                ),
                _buildTdWidget(
                  const ShimmerBox(width: 140, height: 16),
                  flex: 4,
                ),
                _buildTdWidget(
                  const ShimmerBox(width: 120, height: 16),
                  flex: 3,
                ),
                _buildTdWidget(
                  const ShimmerBox(width: 40, height: 16),
                  flex: 3,
                ),
                _buildTdWidget(
                  const ShimmerBox(width: 32, height: 32, borderRadius: 6),
                  width: 72,
                  isLast: true,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
