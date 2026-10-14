import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/widgets/common_loader.dart';
import '../../../app/widgets/common_error_widget.dart';
import '../../../app/widgets/common_pagination.dart';
import '../../home/widgets/app_drawer.dart';
import '../../home/widgets/dashboard_app_bar.dart';
import '../controller/qr_labels_controller.dart';
import '../model/qr_labels_model.dart';

class ProjectQrLabelsView extends GetView<QrLabelsController> {
  const ProjectQrLabelsView({super.key});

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
                if (controller.isLoading.value) {
                  return const CommonLoader();
                }

                if (controller.errorMessage.isNotEmpty) {
                  return CommonErrorWidget(
                    message: controller.errorMessage.value,
                    onRetry: () => controller.loadBundleLabelsData(
                      controller.selectedProjectId.value,
                    ),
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
                      // Back Button
                      ElevatedButton.icon(
                        onPressed: () {
                          if (controller.showingBundlesView.value) {
                            controller.showingBundlesView.value = false;
                            controller.clearSearch();
                            controller.currentPage.value = 1;
                          } else {
                            Get.back();
                          }
                        },
                        icon: const Icon(
                          Icons.arrow_back,
                          size: 16,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Back',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Header Toolbar
                      _buildHeaderToolbar(),
                      const SizedBox(height: 20),

                      // Filter Row
                      _buildFilterRow(),
                      const SizedBox(height: 16),

                      // Bundle QR Labels Table Card
                      _buildBundleTableCard(context),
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

  Widget _buildHeaderToolbar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Obx(
                () => Text(
                  '${controller.selectedProjectName.value} - QR Labels',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Generate, manage, and print QR labels for bundles and pallets to enable tracking and verification across plant and field operations.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        OutlinedButton.icon(
          onPressed: controller.exportVisibleData,
          icon: const Icon(
            Icons.ios_share,
            size: 14,
            color: AppColors.textPrimary,
          ),
          label: const Text(
            'Export',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppColors.inputBorder),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterRow() {
    return Row(
      children: [
        // Search Input
        Container(
          width: 240,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.inputBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.search,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: controller.searchController,
                  onChanged: (val) => controller.searchQuery.value = val,
                  onSubmitted: (val) => controller.searchQuery.value = val,
                  decoration: InputDecoration(
                    hintText: 'Search',
                    hintStyle: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    suffixIcon: Obx(
                      () => controller.searchQuery.value.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.clear,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                              splashRadius: 16,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: controller.clearSearch,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        // Select Project Filter Dropdown
        Obx(
          () => PopupMenuButton<String>(
            onSelected: (val) => controller.selectProjectFilter(val),
            itemBuilder: (context) => controller.availableProjects
                .map(
                  (proj) => PopupMenuItem<String>(
                    value: proj,
                    child: Text(proj, style: const TextStyle(fontSize: 12)),
                  ),
                )
                .toList(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.inputBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.filter_alt_outlined,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    controller.selectedProjectFilter.value,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Spacer(),

        // Sort By Dropdown
        Obx(
          () => PopupMenuButton<String>(
            onSelected: (val) => controller.selectSort(val),
            itemBuilder: (context) => ['Latest', 'Oldest', 'Bundle ID']
                .map(
                  (s) => PopupMenuItem<String>(
                    value: s,
                    child: Text(s, style: const TextStyle(fontSize: 12)),
                  ),
                )
                .toList(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.inputBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.filter_list,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Sort by : ${controller.selectedSort.value}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBundleTableCard(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final minWidth = 720.0;
          final tableWidth =
              constraints.maxWidth < minWidth ? minWidth : constraints.maxWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Obx(() {
                if (controller.showingBundlesView.value) {
                  return _buildBundlesQrTable();
                }
                return _buildPackingListsQrTable(context);
              }),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPackingListsQrTable(BuildContext context) {
    return Column(
      children: [
        Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            border: Border(bottom: BorderSide(color: AppColors.divider)),
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                _buildGridTh(
                  width: 44,
                  child: Center(
                    child: Obx(() => Checkbox(
                          value: controller.visiblePacking.isNotEmpty &&
                              controller.visiblePacking
                                  .every((item) => item.isSelected),
                          onChanged: (val) =>
                              controller.toggleSelectAllPacking(val),
                          activeColor: const Color(0xFF6366F1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4)),
                        )),
                  ),
                ),
                _buildGridTh(
                    flex: 2,
                    child: const Text('Packing ID',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary))),
                _buildGridTh(
                    flex: 2,
                    child: const Text('Load ID',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary))),
                _buildGridTh(
                    flex: 2,
                    child: const Text('Truck',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary))),
                _buildGridTh(
                    flex: 1,
                    child: const Text('Bundles',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary))),
                _buildGridTh(
                    flex: 2,
                    child: const Text('Weight',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary))),
                _buildGridTh(
                    flex: 2,
                    child: const Text('Status',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary))),
                _buildGridTh(
                    flex: 3,
                    isLast: true,
                    child: const Text('Actions',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary))),
              ],
            ),
          ),
        ),
        Obx(() {
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: controller.visiblePacking.length,
            separatorBuilder: (context, index) =>
                const Divider(height: 1, color: AppColors.divider),
            itemBuilder: (context, index) {
              final item = controller.visiblePacking[index];
              return IntrinsicHeight(
                child: Row(
                  children: [
                    _buildGridTd(
                      width: 44,
                      child: Center(
                        child: Checkbox(
                          value: item.isSelected,
                          onChanged: (val) {
                            item.isSelected = val ?? false;
                            controller.packingListItems.refresh();
                          },
                          activeColor: const Color(0xFF6366F1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                    ),
                    _buildGridTd(
                        flex: 2,
                        child: Text(item.packingId,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary))),
                    _buildGridTd(
                        flex: 2,
                        child: Text(item.loadId,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary))),
                    _buildGridTd(
                        flex: 2,
                        child: Text(item.truck,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary))),
                    _buildGridTd(
                        flex: 1,
                        child: Text('${item.bundlesCount}',
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary))),
                    _buildGridTd(
                        flex: 2,
                        child: Text(item.weight,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary))),
                    _buildGridTd(
                        flex: 2,
                        child: Align(
                            alignment: Alignment.centerLeft,
                            child: _buildStatusBadge(item.status))),
                    _buildGridTd(
                      flex: 3,
                      isLast: true,
                      child: Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: () =>
                                _showFullQrModalDialog(context, item),
                            icon: const Icon(Icons.qr_code_2_rounded,
                                size: 14, color: Colors.white),
                            label: const Text('View QR',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6366F1),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () => controller.openBundles(item),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF06B6D4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6)),
                            ),
                            child: const Text('View Bundles',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        }),
      ],
    );
  }

  Widget _buildBundlesQrTable() {
    return Column(
      children: [
        // Header Row
        Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            border: Border(bottom: BorderSide(color: AppColors.divider)),
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                _buildGridTh(
                  width: 44,
                  child: Center(
                    child: Obx(() => Checkbox(
                          value: controller.bundleLabelsList.isNotEmpty &&
                              controller.bundleLabelsList
                                  .every((item) => item.isSelected),
                          onChanged: (val) =>
                              controller.toggleSelectAllBundles(val),
                          activeColor: const Color(0xFF6366F1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4)),
                        )),
                  ),
                ),
                _buildGridTh(
                    flex: 2,
                    child: const Text('Bundle ID',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary))),
                _buildGridTh(
                    flex: 2,
                    child: const Text('Load ID',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary))),
                _buildGridTh(
                  flex: 2,
                  child: Row(
                    children: const [
                      Text('Parts',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary)),
                      SizedBox(width: 4),
                      Icon(Icons.swap_vert,
                          size: 14, color: AppColors.textSecondary),
                    ],
                  ),
                ),
                _buildGridTh(
                  flex: 2,
                  child: Row(
                    children: const [
                      Text('Weight',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary)),
                      SizedBox(width: 4),
                      Icon(Icons.swap_vert,
                          size: 14, color: AppColors.textSecondary),
                    ],
                  ),
                ),
                _buildGridTh(
                  flex: 2,
                  child: Row(
                    children: const [
                      Text('Length',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary)),
                      SizedBox(width: 4),
                      Icon(Icons.swap_vert,
                          size: 14, color: AppColors.textSecondary),
                    ],
                  ),
                ),
                _buildGridTh(
                    flex: 2,
                    child: const Text('Status',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary))),
                _buildGridTh(
                    flex: 3,
                    isLast: true,
                    child: const Text('Actions',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary))),
              ],
            ),
          ),
        ),

        // Data Rows
        Obx(() {
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: controller.visibleBundles.length,
            separatorBuilder: (context, index) =>
                const Divider(height: 1, color: AppColors.divider),
            itemBuilder: (context, index) {
              final item = controller.visibleBundles[index];
              return IntrinsicHeight(
                child: Row(
                  children: [
                    _buildGridTd(
                      width: 44,
                      child: Center(
                        child: Checkbox(
                          value: item.isSelected,
                          onChanged: (val) => controller.toggleSelectBundle(
                              controller.bundleLabelsList.indexOf(item), val),
                          activeColor: const Color(0xFF6366F1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                    ),
                    _buildGridTd(
                        flex: 2,
                        child: Text(item.bundleId,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary))),
                    _buildGridTd(
                        flex: 2,
                        child: Text(item.loadId,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary))),
                    _buildGridTd(
                        flex: 2,
                        child: Text(item.parts,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary))),
                    _buildGridTd(
                        flex: 2,
                        child: Text(item.weight,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary))),
                    _buildGridTd(
                        flex: 2,
                        child: Text(item.length,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary))),
                    _buildGridTd(
                        flex: 2,
                        child: Align(
                            alignment: Alignment.centerLeft,
                            child: _buildStatusBadge(item.status))),
                    _buildGridTd(
                      flex: 3,
                      isLast: true,
                      child: Row(
                        children: [
                          ElevatedButton(
                            onPressed: () =>
                                controller.showQrCodeDialog(item),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF3B82F6),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6)),
                            ),
                            child: const Text('View',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white)),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () => controller.printBundle(item),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00B5AD),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6)),
                            ),
                            child: const Text('Print',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        }),
      ],
    );
  }

  String _formatStatusText(String rawStatus) {
    if (rawStatus.isEmpty) return 'Generated';
    final s = rawStatus.trim().toLowerCase();
    if (s == 'assigned_to_truck' || s == 'generated' || s == 'created' || s == 'pending') {
      return 'Generated';
    }
    return rawStatus
        .split('_')
        .map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '')
        .join(' ');
  }

  Widget _buildStatusBadge(String rawStatus) {
    final displayStatus = _formatStatusText(rawStatus);
    final isPrinted = displayStatus.toLowerCase() == 'printed';
    final isGenerated = displayStatus.toLowerCase() == 'generated';

    final bgColor = isPrinted
        ? const Color(0xFFDCFCE7)
        : isGenerated
            ? const Color(0xFFE0F2FE)
            : const Color(0xFFF3F4F6);
    final textColor = isPrinted
        ? const Color(0xFF166534)
        : isGenerated
            ? const Color(0xFF0369A1)
            : const Color(0xFF374151);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              displayStatus,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            isPrinted
                ? Icons.check_circle_outline
                : isGenerated
                    ? Icons.cancel_outlined
                    : Icons.adjust,
            size: 12,
            color: textColor,
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationFooter() {
    return Obx(
      () => CommonPaginationFooter(
        currentPage: controller.currentPage.value,
        totalPages: controller.totalPages,
        totalEntries: controller.filteredCount,
        rowsPerPage: controller.rowsPerPage.value,
        onPageChanged: controller.changePage,
        onRowsPerPageChanged: controller.changeRows,
      ),
    );
  }

  void _showFullQrModalDialog(
    BuildContext context,
    PackingListQrItemModel item,
  ) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 820,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.inputBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Back',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () => controller.exportPackingLabel(item),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B5CF6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Download PDF',
                        style: TextStyle(fontSize: 12, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () =>
                          controller.exportPackingLabel(item, excel: true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B5CF6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Export Excel',
                        style: TextStyle(fontSize: 12, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.inputBorder),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: QrImageView(
                        data: controller.packingPayload(item),
                        size: 140,
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'project=${controller.selectedProjectName.value}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Shipper :  shipper=${item.shipper}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Load :  load_id=${item.packingId}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Bundles :  bundle_ids=${item.bundles.map((b) => b.bundleId).join(", ")}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Parts :  parts=${item.bundles.map((b) => b.parts).toSet().join(", ")}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Weight :  weight=${item.weight}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'URL :  ${controller.packingPayload(item)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Load Information',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _infoPair('Packing List ID', item.packingId),
                          _infoPair('Load ID', item.loadId),
                          _infoPair(
                            'Project',
                            controller.selectedProjectName.value,
                          ),
                          _infoPair('Truck', item.truck),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Packing Summary',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _infoPair('Total Bundles', '${item.bundlesCount}'),
                          _infoPair(
                            'Total Items',
                            '${item.totalItemsCount > 0 ? item.totalItemsCount : item.bundlesCount * 2}',
                          ),
                          _infoPair('Total weight', item.weight),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Bundle List',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: const [
                      SizedBox(
                        width: 30,
                        child: Text(
                          '#',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Bundle ID',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Part Number',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Quantity',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Length',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Weight',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Status',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: item.bundles.length,
                  separatorBuilder: (ctx, idx) =>
                      const Divider(height: 1, color: AppColors.divider),
                  itemBuilder: (ctx, idx) {
                    final bundleList = item.bundles;
                    final bundle = bundleList[idx];
                    final itemPart = bundle.items.isNotEmpty
                        ? bundle.items.first.partNumber
                        : bundle.parts;
                    final itemQty = bundle.items.isNotEmpty
                        ? bundle.items.first.quantity
                        : (bundle.totalQty > 0 ? bundle.totalQty : 1);
                    final itemLen = bundle.items.isNotEmpty
                        ? bundle.items.first.length
                        : bundle.length;
                    final itemWt = bundle.items.isNotEmpty
                        ? bundle.items.first.weight
                        : bundle.weight;

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 30,
                            child: Text(
                              '${idx + 1}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              bundle.bundleId,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              itemPart,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              '$itemQty',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              itemLen,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              itemWt,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              bundle.status,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoPair(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridTh({
    double? width,
    int? flex,
    required Widget child,
    bool isLast = false,
  }) {
    final content = Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: child,
    );
    if (flex != null) {
      return Expanded(flex: flex, child: content);
    }
    return content;
  }

  Widget _buildGridTd({
    double? width,
    int? flex,
    required Widget child,
    bool isLast = false,
  }) {
    final content = Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: child,
    );
    if (flex != null) {
      return Expanded(flex: flex, child: content);
    }
    return content;
  }
}
