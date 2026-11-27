import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/widgets/app_back_button.dart';
import '../../../app/widgets/app_shimmer.dart';
import '../../../app/widgets/common_loader.dart';
import '../../../app/widgets/common_pagination.dart';
import '../../home/widgets/app_drawer.dart';
import '../../home/widgets/dashboard_app_bar.dart';
import '../controller/item_cost_controller.dart';

class ItemCostListView extends GetView<ItemCostController> {
  const ItemCostListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      drawer: const AppDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            const DashboardAppBar(),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value && controller.itemCosts.isEmpty) {
                  return const CommonLoader();
                }

                if (controller.errorMessage.value.isNotEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(controller.errorMessage.value),
                        TextButton(
                          onPressed: controller.loadItemCosts,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Navigation & Top Action Buttons
                      _buildHeaderToolbar(context),

                      const SizedBox(height: 20),

                      // KPI Cards Row
                      _buildKpiSummaryCards(),

                      const SizedBox(height: 24),

                      // Filter & Search Controls Bar
                      _buildFilterControlsBar(),

                      const SizedBox(height: 16),

                      // Part Cost Table Container
                      _buildPartCostTable(context),
                      Obx(
                        () => CommonPaginationFooter(
                          currentPage: controller.currentPage.value,
                          totalPages: controller.totalPages,
                          totalEntries: controller.totalItems.value,
                          rowsPerPage: controller.rowsPerPage.value,
                          onPageChanged: controller.changePage,
                          onRowsPerPageChanged: controller.changeRows,
                        ),
                      ),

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
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 720;
        final showCheckBomInline = constraints.maxWidth >= 960;

        final exportBtn = _buildExportSmdButton(context);
        final addBtn = _buildAddPartCostButton(context);
        final bomBtn = showCheckBomInline ? _buildCheckBomCostingButton(context) : null;

        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (AppBackButton.shouldShow(context)) ...[
                    const AppBackButton(),
                    const SizedBox(width: 8),
                  ],
                  const Expanded(
                    child: Text(
                      'Item Cost List',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: exportBtn),
                  const SizedBox(width: 8),
                  Expanded(child: addBtn),
                ],
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (AppBackButton.shouldShow(context)) ...[
              const AppBackButton(),
              const SizedBox(width: 12),
            ],
            const Text(
              'Item Cost List',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const Spacer(),
            exportBtn,
            const SizedBox(width: 10),
            if (bomBtn != null) ...[
              bomBtn,
              const SizedBox(width: 10),
            ],
            addBtn,
            if (!showCheckBomInline) ...[
              const SizedBox(width: 4),
            ],
          ],
        );
      },
    );
  }

  Widget _buildExportSmdButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => controller.exportFile(context),
      icon: const Icon(
        Icons.file_upload_outlined,
        size: 16,
        color: Color(0xFF334155),
      ),
      label: const Text(
        'Export SMD list',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF334155),
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFFCBD5E1)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
    );
  }

  Widget _buildCheckBomCostingButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => controller.openUploadBomDialog(context),
      icon: const Icon(
        Icons.manage_search_outlined,
        size: 16,
        color: Color(0xFF475569),
      ),
      label: const Text(
        'Check BOM Costing',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF475569),
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFFCBD5E1)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
    );
  }

  Widget _buildAddPartCostButton(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () => controller.openAddPartCostDialog(context),
      icon: const Icon(Icons.add_circle_outline, size: 16, color: Colors.white),
      label: const Text(
        'Add New Item/Part Cost',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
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
    );
  }

  Widget _buildKpiSummaryCards() {
    final s = controller.summary.value;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 1000;

        final card1 = _buildKpiCard(
          title: 'Total Item Cost',
          value: '\$${s.totalItemCost.toStringAsFixed(2)}',
          color: const Color(0xFF1D68FE),
          iconWidget: const Text(
            '\$',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w400,
              color: Colors.white,
            ),
          ),
        );

        final card2 = _buildKpiCard(
          title: 'Total Items',
          value: '${s.totalItems}',
          color: const Color(0xFF16A34A),
          iconWidget: const Icon(
            Icons.trending_up,
            size: 26,
            color: Colors.white,
          ),
        );

        final card3 = _buildKpiCard(
          title: 'New Added',
          value: '${s.newAdded}',
          color: const Color(0xFFFF5500),
          iconWidget: const Icon(
            Icons.description_outlined,
            size: 24,
            color: Colors.white,
          ),
        );

        if (isWide) {
          return Row(
            children: [
              Expanded(child: card1),
              const SizedBox(width: 16),
              Expanded(child: card2),
              const SizedBox(width: 16),
              Expanded(child: card3),
            ],
          );
        }

        // On tablet portrait / medium width: 2-column layout matching web screenshot
        return Column(
          children: [
            Row(
              children: [
                Expanded(child: card1),
                const SizedBox(width: 16),
                Expanded(child: card2),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: card3),
                const SizedBox(width: 16),
                const Expanded(child: SizedBox()),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required Color color,
    required Widget iconWidget,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          iconWidget,
        ],
      ),
    );
  }

  Widget _buildFilterControlsBar() {
    return Row(
      children: [
        // Search bar
        Container(
          width: 220,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: TextFormField(
            initialValue: controller.searchQuery.value,
            onChanged: (val) => controller.filterSearchResults(val),
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(
              hintText: 'Search',
              hintStyle: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
              prefixIcon: Icon(
                Icons.search,
                size: 16,
                color: Color(0xFF94A3B8),
              ),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
        const SizedBox(width: 10),

        // Categories dropdown
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: controller.category.value,
              onChanged: (value) => controller.category.value = value ?? '',
              items:
                  <String>{
                        '',
                        ...controller.categories,
                        controller.category.value,
                      }
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.isEmpty ? 'All Categories' : value),
                        ),
                      )
                      .toList(),
            ),
          ),
        ),

        const Spacer(),

        // Sort by dropdown
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Row(
            children: [
              const Icon(Icons.tune, size: 14, color: Color(0xFF475569)),
              const SizedBox(width: 6),
              const Text(
                'Sort by : ',
                style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
              ),
              DropdownButtonHideUnderline(
                child: Obx(
                  () => DropdownButton<String>(
                    value: controller.sortBy.value,
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      size: 16,
                      color: Color(0xFF475569),
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                    onChanged: (val) {
                      if (val != null) controller.sortBy.value = val;
                    },
                    items: ['Latest', 'Name A-Z', 'MBS Cost High-Low']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPartCostTable(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(18),
            child: Text(
              'Part Cost List',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: 1540,
              child: Column(
                children: [
                  // Table Header matching web columns exactly
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    color: const Color(0xFFF8FAFC),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 32,
                          child: Checkbox(
                            value: controller.selectAll.value,
                            onChanged: controller.toggleSelectAll,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                        ),
                        _buildTh(
                          'Category',
                          flex: 2,
                          sortable: true,
                          onTap: () => controller.sortByColumn('Category'),
                        ),
                        _buildTh(
                          'Part Name',
                          flex: 3,
                          sortable: true,
                          onTap: () => controller.sortByColumn('Part Name'),
                        ),
                        _buildTh(
                          'Part Colour',
                          flex: 2,
                          sortable: true,
                          onTap: () => controller.sortByColumn('Part Colour'),
                        ),
                        _buildTh(
                          'Cost Unit',
                          flex: 1,
                          sortable: true,
                          onTap: () => controller.sortByColumn('Cost Unit'),
                        ),
                        _buildTh(
                          'MBS Cost',
                          flex: 1,
                          sortable: true,
                          onTap: () => controller.sortByColumn('MBS Cost'),
                        ),
                        _buildTh(
                          'Current Market Cost',
                          flex: 2,
                          sortable: true,
                          onTap: () =>
                              controller.sortByColumn('Current Market Cost'),
                        ),
                        _buildTh(
                          'Labor Cost',
                          flex: 1,
                          sortable: true,
                          onTap: () => controller.sortByColumn('Labor Cost'),
                        ),
                        _buildTh(
                          'Additional Cost',
                          flex: 1,
                          sortable: true,
                          onTap: () =>
                              controller.sortByColumn('Additional Cost'),
                        ),
                        _buildTh(
                          'Material Cost',
                          flex: 1,
                          sortable: true,
                          onTap: () => controller.sortByColumn('Material Cost'),
                        ),
                        _buildTh(
                          'Description',
                          flex: 3,
                          sortable: true,
                          onTap: () => controller.sortByColumn('Description'),
                        ),
                        const SizedBox(
                          width: 60,
                          child: Center(
                            child: Text(
                              'Actions',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),

                  // Table Rows
                  Obx(() {
                    if (controller.isTableLoading.value) {
                      return _buildTableShimmer();
                    }
                    if (controller.filteredItemCosts.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: Text(
                            'No item costs found.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: controller.filteredItemCosts.length,
                      separatorBuilder: (ctx, idx) =>
                          const Divider(height: 1, color: Color(0xFFF1F5F9)),
                      itemBuilder: (ctx, index) {
                        final item = controller.filteredItemCosts[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 32,
                                child: Checkbox(
                                  value: item.isSelected,
                                  onChanged: (val) =>
                                      controller.toggleSelectItem(item, val),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  side: const BorderSide(
                                    color: Color(0xFFCBD5E1),
                                  ),
                                ),
                              ),
                              _buildTd(
                                item.category.isNotEmpty ? item.category : '—',
                                flex: 2,
                              ),
                              _buildTd(
                                item.partName.isNotEmpty ? item.partName : '—',
                                flex: 3,
                                isBold: true,
                              ),
                              _buildTd(
                                item.partColor.isNotEmpty ? item.partColor : '',
                                flex: 2,
                              ),
                              _buildTd(
                                item.costUnit.isNotEmpty ? item.costUnit : 'EA',
                                flex: 1,
                              ),
                              _buildTd(
                                _formatCostNumber(item.mbsCost),
                                flex: 1,
                              ),
                              _buildTd(
                                _formatCostNumber(item.currentMarketCost),
                                flex: 2,
                              ),
                              _buildTd(
                                _formatCostNumber(item.laborCost),
                                flex: 1,
                              ),
                              _buildTd(
                                _formatCostNumber(item.additionalCost),
                                flex: 1,
                              ),
                              _buildTd(
                                _formatCostNumber(item.materialCost),
                                flex: 1,
                              ),
                              _buildTd(
                                item.description.isNotEmpty
                                    ? item.description
                                    : '—',
                                flex: 3,
                              ),
                              SizedBox(
                                width: 60,
                                child: Center(
                                  child: ElevatedButton(
                                    onPressed: () => controller
                                        .openEditPartCostDialog(context, item),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF2563EB),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 6,
                                      ),
                                      elevation: 0,
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                    child: const Text(
                                      'Edit',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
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

  String _formatCostNumber(double? val) {
    if (val == null) return '0';
    if (val.truncateToDouble() == val) {
      return val.toInt().toString();
    }
    return val.toString();
  }

  Widget _buildTh(
    String title, {
    int flex = 1,
    bool sortable = false,
    VoidCallback? onTap,
  }) {
    return Expanded(
      flex: flex,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: const BoxDecoration(
            border: Border(right: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
              if (sortable) ...[
                const SizedBox(width: 2),
                const Icon(Icons.swap_vert, size: 12, color: Color(0xFF94A3B8)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTd(String text, {int flex = 1, bool isBold = false}) {
    return Expanded(
      flex: flex,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
        ),
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w400,
            color: isBold ? const Color(0xFF0F172A) : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  Widget _buildTableShimmer() {
    return AppShimmer(
      child: Column(
        children: List.generate(5, (index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: const [
                SizedBox(
                  width: 32,
                  child: ShimmerBox(width: 18, height: 18, borderRadius: 4),
                ),
                Expanded(flex: 2, child: ShimmerBox(width: 70, height: 16)),
                Expanded(flex: 3, child: ShimmerBox(width: 110, height: 16)),
                Expanded(flex: 2, child: ShimmerBox(width: 60, height: 16)),
                Expanded(flex: 1, child: ShimmerBox(width: 40, height: 16)),
                Expanded(flex: 1, child: ShimmerBox(width: 40, height: 16)),
                Expanded(flex: 2, child: ShimmerBox(width: 50, height: 16)),
                Expanded(flex: 1, child: ShimmerBox(width: 40, height: 16)),
                Expanded(flex: 1, child: ShimmerBox(width: 40, height: 16)),
                Expanded(flex: 1, child: ShimmerBox(width: 40, height: 16)),
                Expanded(flex: 3, child: ShimmerBox(width: 120, height: 16)),
                SizedBox(
                  width: 60,
                  child: ShimmerBox(width: 40, height: 20, borderRadius: 4),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
