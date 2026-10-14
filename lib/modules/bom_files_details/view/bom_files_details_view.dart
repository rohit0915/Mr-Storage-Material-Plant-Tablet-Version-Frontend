import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/widgets/common_pagination.dart';
import '../../home/widgets/app_drawer.dart';
import '../../home/widgets/dashboard_app_bar.dart';
import '../controller/bom_files_details_controller.dart';
import '../widgets/bom_details_shimmer.dart';

class BomFilesDetailsView extends GetView<BomFilesDetailsController> {
  const BomFilesDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            // Fixed Top App Bar
            const DashboardAppBar(),

            // Header Navigation & Actions Bar (Always visible)
            _buildHeaderToolbar(),

            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const BomDetailsShimmer();
                }

                final isConsolidatedMode =
                    Get.parameters['mode'] == 'consolidated';
                final hasSummaryOrItems =
                    controller.summary.value != null ||
                    controller.bomItems.isNotEmpty;

                if (isConsolidatedMode && !hasSummaryOrItems) {
                  return _buildConsolidatedNotGeneratedCard();
                }

                if (controller.errorMessage.value.isNotEmpty &&
                    !hasSummaryOrItems) {
                  return _buildErrorStateCard();
                }

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),

                      // Main Content Card
                      _buildMainContentCard(),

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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Row(
        children: [
          ElevatedButton.icon(
            onPressed: () => Get.back(),
            icon: const Icon(Icons.arrow_back, size: 16, color: Colors.white),
            label: const Text(
              'Back',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
          ),
          const SizedBox(width: 16),
          const Text(
            'BOM Files Details',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),

          Obx(() {
            final hasBomData =
                (controller.bomItems.isNotEmpty ||
                    controller.summary.value != null) &&
                controller.errorMessage.value.isEmpty;
            final isConfirmed =
                (controller.isConfirmed.value ||
                    Get.parameters['mode'] == 'consolidated') &&
                hasBomData;
            final unpriced =
                controller.missingSummary.value?.missingItemQty ?? 0;

            final isConsolidatedMode = Get.parameters['mode'] == 'consolidated';
            if (isConfirmed) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Download Excel Button (Shown when BOM is present & confirmed)
                  ElevatedButton.icon(
                    onPressed: () => controller.downloadExcel(),
                    icon: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16A34A),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const Icon(
                        Icons.grid_on,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                    label: const Text(
                      'Download Excel',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      elevation: 0,
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                  if (isConsolidatedMode) ...[
                    const SizedBox(width: 10),

                    // Share with Shippers Button (Shown ONLY when mode is consolidated)
                    ElevatedButton(
                      onPressed: () => controller.shareWithShippers(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7C3AED),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        'Share with Shippers',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            }

            if (!hasBomData || controller.buildingId.value.isEmpty) {
              return const SizedBox.shrink();
            }

            return ElevatedButton.icon(
              onPressed: unpriced > 0 || controller.isConfirming.value
                  ? null
                  : controller.confirmBom,
              icon: const Icon(Icons.check_circle_outline, size: 16),
              label: Text(
                controller.isConfirming.value ? 'Confirming...' : 'Confirm BOM',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMainContentCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Container(
        padding: const EdgeInsets.all(24.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.inputBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Project Title Header Box
            Obx(
              () {
                final rawId = controller.bomId.value;
                final formattedBomId = rawId.length > 6
                    ? '#BOM-${rawId.substring(rawId.length - 6).toUpperCase()}'
                    : (rawId.isNotEmpty ? '#BOM-${rawId.toUpperCase()}' : 'N/A');
                final bName = controller.buildingName.value.trim();
                final subtitle = (bName.isNotEmpty &&
                        !bName.endsWith('N/A') &&
                        !bName.endsWith('null'))
                    ? bName
                    : 'BOM ID: $formattedBomId';
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Project: ${controller.projectName.value} | $subtitle',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF334155),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Middle Section: Summary Cards
            Row(
              children: [
                Expanded(child: _buildBOMSummaryBox()),
                const SizedBox(width: 24),
                Expanded(child: _buildPricingSummaryBox()),
              ],
            ).paddingOnly(bottom: 24),

            // BOM Line Items Header
            _buildBomLineItemsHeader().paddingOnly(bottom: 24),

            // BOM Data Table
            _buildBomDataTable(),

            Obx(() {
              if (controller.totalPages <= 1 &&
                  controller.totalEntries.value <=
                      controller.rowsPerPage.value) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 16),
                child: CommonPaginationFooter(
                  currentPage: controller.currentPage.value,
                  totalPages: controller.totalPages,
                  rowsPerPage: controller.rowsPerPage.value,
                  totalEntries: controller.totalEntries.value,
                  rowsPerPageOptions: const [20, 50, 100],
                  onPageChanged: controller.changePage,
                  onRowsPerPageChanged: controller.changeRowsPerPage,
                ),
              );
            }),

            const SizedBox(height: 24),

            const Text(
              'Received By:',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBOMSummaryBox() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'BOM Summary',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 24),
          Obx(() {
            final total = controller.summary.value?.totalItems ?? 0;
            final missing =
                controller.missingSummary.value?.missingItemQty ?? 0;
            final priced = total - missing;
            return Column(
              children: [
                _buildSummaryRow('Total Items', '$total'),
                const SizedBox(height: 16),
                _buildSummaryRow(
                  'Total Weight',
                  controller.summary.value?.totalWeight ?? '0 lbs',
                ),
                const SizedBox(height: 16),
                _buildSummaryRow('Priced Items', '$priced'),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPricingSummaryBox() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pricing Summary',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 24),
          Obx(() {
            final totalCost = controller.summary.value?.totalCost ?? '\$0.00';
            final unpricedQty =
                controller.missingSummary.value?.missingItemQty ?? 0;
            return Column(
              children: [
                _buildSummaryRow('Total Cost', totalCost),
                const SizedBox(height: 16),
                _buildSummaryRow('Unpriced Items QTY', '$unpricedQty'),
                const SizedBox(height: 16),
                const SizedBox(height: 19), // Match height of 3 rows
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildBomLineItemsHeader() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF334155), width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left Logo
            Expanded(
              flex: 3,
              child: Container(
                padding: const EdgeInsets.all(16),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  border: Border(
                    right: BorderSide(color: Color(0xFF334155), width: 1.5),
                  ),
                ),
                child: Image.asset(
                  'assets/images/logo.png',
                  height: 48,
                  errorBuilder: (context, error, stackTrace) => const Text(
                    'STEEL BUILDING DEPOT',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: Color(0xFF1E3A8A),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
            // Middle Details
            Expanded(
              flex: 5,
              child: Column(
                children: [
                  // Title
                  Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Color(0xFF334155),
                          width: 1.5,
                        ),
                      ),
                    ),
                    child: const Text(
                      'BOM LINE ITEMS',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF334155),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  // Customer row
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: Color(0xFF334155),
                            width: 1.5,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Container(
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                border: Border(
                                  right: BorderSide(
                                    color: Color(0xFF334155),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              child: const Text(
                                'Customer:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 6,
                            child: Container(
                              alignment: Alignment.center,
                              child: Obx(
                                () => Text(
                                  controller.customerName.value,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Project row
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Container(
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              border: Border(
                                right: BorderSide(
                                  color: Color(0xFF334155),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            child: const Text(
                              'Project Name:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 6,
                          child: Container(
                            alignment: Alignment.center,
                            child: Obx(
                              () => Text(
                                controller.projectName.value,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Right Metadata
            Expanded(
              flex: 4,
              child: Container(
                decoration: const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: Color(0xFF334155), width: 1.5),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: Color(0xFF334155),
                            width: 1.5,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Container(
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                border: Border(
                                  right: BorderSide(
                                    color: Color(0xFF334155),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              child: const Text(
                                'Date',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 6,
                            child: Container(
                              alignment: Alignment.center,
                              child: Obx(
                                () => Text(
                                  controller.date.value,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 4,
                            child: Container(
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                border: Border(
                                  right: BorderSide(
                                    color: Color(0xFF334155),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              child: const Text(
                                'Job Id',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 6,
                            child: Container(
                              alignment: Alignment.center,
                              child: Obx(
                                () => Text(
                                  controller.jobId.value,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF334155),
          ),
        ),
      ],
    );
  }

  Widget _buildBomDataTable() {
    return Container(
      decoration: const BoxDecoration(color: Colors.white),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tabs
          _buildTabBar(),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: SizedBox(
              width: 1200,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Table Header
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Color(0xFFF1F5F9),
                          width: 1.5,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        _buildTh('QTY', flex: 1, sortable: true),
                        _buildTh('MARK', flex: 1, sortable: true),
                        _buildTh('DESCRIPTION', flex: 2),
                        _buildTh('PART', flex: 2),
                        _buildTh('COLOR', flex: 1),
                        _buildTh('THICK', flex: 1),
                        _buildTh('LENGTH', flex: 2, sortable: true),
                        _buildTh('WEIGHT', flex: 2, sortable: true),
                        _buildTh('AMOUNT', flex: 1, sortable: true),
                      ],
                    ),
                  ),
                  // Rows grouped by category
                  Obx(() {
                    if (controller.bomItems.isEmpty) {
                      final currentFilter = controller.selectedTabIndex.value <
                              BomFilesDetailsController.filters.length
                          ? BomFilesDetailsController.filters[controller.selectedTabIndex.value]
                          : 'current';
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 24,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 48),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: const BoxDecoration(
                                color: Color(0xFFF8FAFC),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.inbox_outlined,
                                size: 36,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'No BOM items found',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'There are no line items matching the "$currentFilter" filter.',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // Group items by category
                    final groupedItems = <String, List<dynamic>>{};
                    for (var item in controller.bomItems) {
                      final category = item.category.isNotEmpty
                          ? item.category
                          : 'OTHER';
                      if (!groupedItems.containsKey(category)) {
                        groupedItems[category] = [];
                      }
                      groupedItems[category]!.add(item);
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: groupedItems.entries.map((entry) {
                        final categoryName = entry.key;
                        final items = entry.value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Category Header
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              color: Colors.white,
                              child: Text(
                                '${categoryName.toUpperCase()} (${items.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Color(
                                    0xFF2563EB,
                                  ), // Blue color like in screenshot
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            // Category Items
                            ...items.map((item) {
                              return Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    child: Row(
                                      children: [
                                        _buildTd('${item.qty}', flex: 1),
                                        _buildTd(item.mark, flex: 1),
                                        _buildTd(
                                          item.description,
                                          flex: 2,
                                          color: const Color(0xFF64748B),
                                        ),
                                        _buildTd(
                                          item.part,
                                          flex: 2,
                                          isBold: true,
                                          color: const Color(0xFF334155),
                                        ),
                                        _buildTd(
                                          item.color.isEmpty
                                              ? '--'
                                              : item.color,
                                          flex: 1,
                                        ),
                                        _buildTd(
                                          item.thick.isEmpty
                                              ? '--'
                                              : item.thick,
                                          flex: 1,
                                        ),
                                        _buildTd(item.length, flex: 2),
                                        _buildTd(
                                          item.weight,
                                          flex: 2,
                                          color: const Color(0xFF2563EB),
                                        ),
                                        _buildTd(
                                          item.amount,
                                          flex: 1,
                                          isBold: true,
                                          color: const Color(0xFF334155),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Divider(
                                    height: 1,
                                    color: Color(0xFFF1F5F9),
                                  ),
                                ],
                              );
                            }),
                          ],
                        );
                      }).toList(),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    final tabs = [
      'All Items',
      'Unpriced Items',
      'Bom Priced',
      'Frame Items',
      'Matched Items',
    ];
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.5),
        ),
      ),
      child: Row(
        children: List.generate(tabs.length, (index) {
          return Obx(() {
            final isSelected = controller.selectedTabIndex.value == index;
            return InkWell(
              onTap: () => controller.selectTab(index),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isSelected
                          ? const Color(0xFF2563EB)
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  tabs[index],
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: isSelected
                        ? const Color(0xFF2563EB)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            );
          });
        }),
      ),
    );
  }

  Widget _buildTh(String title, {int flex = 1, bool sortable = false}) {
    return Expanded(
      flex: flex,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.0),
        decoration: const BoxDecoration(
          border: Border(
            right: BorderSide(color: Color(0xFFE2E8F0), width: 1),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF64748B),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (sortable) ...[
              const SizedBox(width: 3),
              const Icon(Icons.swap_vert, size: 12, color: AppColors.textHint),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildConsolidatedNotGeneratedCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 48.0, horizontal: 32.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.inputBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text(
              'Consolidated BOM Not Generated Yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 12),
            Text(
              'The consolidated Bill of Materials (BOM) has not been generated for this project. Please make sure that BOM files have been uploaded and processed.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorStateCard() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
        child: Container(
          width: 500,
          padding: const EdgeInsets.all(32.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.inputBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF2F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 40,
                  color: Color(0xFFEF4444),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Unable to Load BOM Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Obx(
                () => Text(
                  controller.errorMessage.value,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => controller.loadBomData(),
                icon: const Icon(Icons.refresh, size: 16, color: Colors.white),
                label: const Text(
                  'Retry',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTd(
    String text, {
    int flex = 1,
    bool isBold = false,
    Color color = const Color(0xFF64748B),
  }) {
    return Expanded(
      flex: flex,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6.0),
        decoration: const BoxDecoration(
          border: Border(
            right: BorderSide(color: Color(0xFFE2E8F0), width: 1),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: color,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 3,
        ),
      ),
    );
  }
}
