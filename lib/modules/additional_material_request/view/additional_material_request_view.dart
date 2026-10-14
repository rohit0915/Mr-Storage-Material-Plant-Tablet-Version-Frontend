import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/widgets/common_loader.dart';
import '../../home/widgets/app_drawer.dart';
import '../../home/widgets/dashboard_app_bar.dart';
import '../controller/additional_material_request_controller.dart';

class AdditionalMaterialRequestView
    extends GetView<AdditionalMaterialRequestController> {
  const AdditionalMaterialRequestView({super.key});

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
                if (controller.isLoading.value) {
                  return const CommonLoader();
                }

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 18,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Navigation Toolbar
                      _buildHeaderToolbar(),
                      const SizedBox(height: 16),

                      // Tabs Toolbar: All Orders | Mismatch Orders
                      _buildTabsToolbar(),
                      const SizedBox(height: 16),

                      // Main Orders Card (All Orders or Mismatch Orders)
                      controller.selectedTab.value == 0
                          ? _buildAllOrdersCard(context)
                          : _buildMismatchOrdersCard(context),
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

  // ---------------------------------------------------------------------------
  // Top Header Toolbar
  // ---------------------------------------------------------------------------
  Widget _buildHeaderToolbar() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Obx(
              () => Text(
                controller.selectedTab.value == 0
                    ? '${controller.projectName.value} - All Orders'
                    : 'Mismatch Orders',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Track and manage all orders in one place',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Tabs Bar: All Orders | Mismatch Orders
  // ---------------------------------------------------------------------------
  Widget _buildTabsToolbar() {
    return Obx(() {
      final isAll = controller.selectedTab.value == 0;
      return Row(
        children: [
          _buildTabButton(
            title: 'All Orders',
            isSelected: isAll,
            onTap: () => controller.setTab(0),
          ),
          const SizedBox(width: 12),
          _buildTabButton(
            title: 'Mismatch Orders',
            isSelected: !isAll,
            onTap: () => controller.setTab(1),
          ),
        ],
      );
    });
  }

  Widget _buildTabButton({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4872C0) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? Colors.transparent : const Color(0xFFE2E8F0),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF4872C0).withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF334155),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Card 1: All Orders
  // ---------------------------------------------------------------------------
  Widget _buildAllOrdersCard(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: All Orders List + Status Filter & Date Filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'All Orders List',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Row(
                  children: [
                    _buildStatusDropdown(),
                    const SizedBox(width: 12),
                    _buildDateFilter(context),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Secondary Controls Row: Rows Per Page & Search
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildRowsPerPageSelector(),
                _buildSearchInput(),
              ],
            ),
          ),

          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(
                top: BorderSide(color: Color(0xFFE2E8F0)),
                bottom: BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
            child: Row(
              children: [
                _buildTh('Order ID', flex: 3),
                _buildTh('Total Length', flex: 3),
                _buildTh('Quantity', flex: 2),
                _buildTh('Order Date', flex: 3, sortable: true),
                _buildTh('Required Date', flex: 3, sortable: true),
                _buildTh('Status', flex: 3),
                const SizedBox(width: 40), // For eye icon action
              ],
            ),
          ),

          // Table Rows
          Obx(() {
            final orders = controller.filteredAllOrders;
            if (orders.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text(
                    'No orders found',
                    style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  ),
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: orders.length,
              separatorBuilder: (ctx, i) =>
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
              itemBuilder: (context, index) {
                final item = orders[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      // Order ID
                      Expanded(
                        flex: 3,
                        child: Text(
                          item.orderId,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                      // Total Length
                      Expanded(
                        flex: 3,
                        child: Text(
                          item.totalLength,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                      // Quantity
                      Expanded(
                        flex: 2,
                        child: Text(
                          '${item.quantity}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                      // Order Date
                      Expanded(
                        flex: 3,
                        child: Text(
                          item.orderDate,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                      // Required Date
                      Expanded(
                        flex: 3,
                        child: Text(
                          item.requiredDate,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                      // Status Badge
                      Expanded(
                        flex: 3,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _buildStatusBadge(item.status),
                        ),
                      ),
                      // Eye Action Icon
                      SizedBox(
                        width: 40,
                        child: IconButton(
                          icon: const Icon(
                            Icons.visibility_outlined,
                            size: 20,
                            color: Color(0xFF1E293B),
                          ),
                          onPressed: () =>
                              controller.showOrderDetailsDialog(item),
                          splashRadius: 18,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          }),

          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // Bottom Pagination Footer
          _buildPaginationFooter(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Card 2: Mismatch Orders
  // ---------------------------------------------------------------------------
  Widget _buildMismatchOrdersCard(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Mismatch Orders List + Search, Status Filter & Date Filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Mismatch Orders List',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Row(
                  children: [
                    _buildSearchInput(),
                    const SizedBox(width: 12),
                    _buildStatusDropdown(),
                    const SizedBox(width: 12),
                    _buildDateFilter(context),
                  ],
                ),
              ],
            ),
          ),

          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(
                top: BorderSide(color: Color(0xFFE2E8F0)),
                bottom: BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
            child: Row(
              children: [
                _buildTh('Order ID', flex: 3),
                _buildTh('Material Name', flex: 3),
                _buildTh('Quantity', flex: 2),
                _buildTh('Received Quantity', flex: 3),
                _buildTh('Quantity Difference', flex: 3, sortable: true),
                _buildTh('Order Date', flex: 3, sortable: true),
                _buildTh('Status', flex: 3),
                const SizedBox(width: 40), // For eye icon action
              ],
            ),
          ),

          // Table Rows
          Obx(() {
            final orders = controller.filteredMismatchOrders;
            if (orders.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text(
                    'No mismatch orders found',
                    style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  ),
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: orders.length,
              separatorBuilder: (ctx, i) =>
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
              itemBuilder: (context, index) {
                final item = orders[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      // Order ID
                      Expanded(
                        flex: 3,
                        child: Text(
                          item.orderId,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                      // Material Name
                      Expanded(
                        flex: 3,
                        child: Text(
                          item.materialName,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                      // Quantity
                      Expanded(
                        flex: 2,
                        child: Text(
                          '${item.quantity}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                      // Received Quantity
                      Expanded(
                        flex: 3,
                        child: Text(
                          '${item.receivedQuantity}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                      // Quantity Difference
                      Expanded(
                        flex: 3,
                        child: Text(
                          '${item.quantityDifference}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                      // Order Date
                      Expanded(
                        flex: 3,
                        child: Text(
                          item.orderDate,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                      // Status Badge
                      Expanded(
                        flex: 3,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _buildStatusBadge(item.status),
                        ),
                      ),
                      // Eye Action Icon
                      SizedBox(
                        width: 40,
                        child: IconButton(
                          icon: const Icon(
                            Icons.visibility_outlined,
                            size: 20,
                            color: Color(0xFF1E293B),
                          ),
                          onPressed: () =>
                              controller.showMismatchDetailsDialog(item),
                          splashRadius: 18,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          }),

          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // Bottom Pagination Footer
          _buildPaginationFooter(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Common UI Elements & Table Helpers
  // ---------------------------------------------------------------------------

  Widget _buildTh(String label, {required int flex, bool sortable = false}) {
    return Expanded(
      flex: flex,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (sortable) ...[
            const SizedBox(width: 4),
            const Icon(
              Icons.arrow_drop_down,
              size: 16,
              color: Color(0xFF64748B),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg;
    final lower = status.toLowerCase();

    if (lower == 'new') {
      bg = const Color(0xFF007BFF);
    } else if (lower.contains('quotation')) {
      bg = const Color(0xFF9333EA);
    } else if (lower.contains('pending')) {
      bg = const Color(0xFFD97706);
    } else if (lower.contains('delivered')) {
      bg = const Color(0xFF16A34A);
    } else if (lower.contains('mismatch')) {
      bg = const Color(0xFFEF4444);
    } else {
      bg = const Color(0xFF2563EB);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        '• $status',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildSearchInput() {
    return Container(
      width: 220,
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      alignment: Alignment.center,
      child: TextField(
        onChanged: (v) => controller.searchQuery.value = v,
        style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B)),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          hintText: 'Search',
          hintStyle: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          prefixIcon: Icon(Icons.search, size: 16, color: Color(0xFF94A3B8)),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildStatusDropdown() {
    return Obx(() {
      return Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        alignment: Alignment.center,
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: controller.selectedStatusFilter.value,
            icon: const Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: Color(0xFF64748B),
            ),
            style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B)),
            onChanged: (v) {
              if (v != null) {
                controller.setStatusFilter(v);
              }
            },
            items: const [
              DropdownMenuItem(
                value: 'Select Order Status',
                child: Text('Select Order Status'),
              ),
              DropdownMenuItem(value: 'All', child: Text('All')),
              DropdownMenuItem(value: 'New', child: Text('New')),
              DropdownMenuItem(
                value: 'Quotation Sent',
                child: Text('Quotation Sent'),
              ),
              DropdownMenuItem(
                value: 'Pending Delivery',
                child: Text('Pending Delivery'),
              ),
              DropdownMenuItem(value: 'Delivered', child: Text('Delivered')),
              DropdownMenuItem(value: 'Mismatch', child: Text('Mismatch')),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildDateFilter(BuildContext context) {
    return Obx(() {
      return InkWell(
        onTap: () => controller.selectDate(context),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                controller.selectedDateFilter.value,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.keyboard_arrow_down,
                size: 16,
                color: Color(0xFF64748B),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildRowsPerPageSelector() {
    return Obx(() {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Row Per Page  ',
            style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
          Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: controller.rowsPerPage.value,
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  size: 14,
                  color: Color(0xFF64748B),
                ),
                style: const TextStyle(fontSize: 11, color: Color(0xFF1E293B)),
                onChanged: (v) {
                  if (v != null) {
                    controller.setRowsPerPage(v);
                  }
                },
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5')),
                  DropdownMenuItem(value: 10, child: Text('10')),
                  DropdownMenuItem(value: 20, child: Text('20')),
                ],
              ),
            ),
          ),
          const Text(
            '  Entries',
            style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
        ],
      );
    });
  }

  Widget _buildPaginationFooter() {
    return Obx(() {
      final current = controller.currentPage.value;
      final total = controller.totalPages.value;

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildRowsPerPageSelector(),
            Row(
              children: [
                _buildPageButton(
                  '<',
                  isArrow: true,
                  enabled: current > 1,
                  onTap: () => controller.prevPage(),
                ),
                _buildPageButton(
                  '1',
                  isSelected: current == 1,
                  onTap: () => controller.setPage(1),
                ),
                _buildPageButton(
                  '2',
                  isSelected: current == 2,
                  onTap: () => controller.setPage(2),
                ),
                _buildPageButton(
                  '3',
                  isSelected: current == 3,
                  onTap: () => controller.setPage(3),
                ),
                _buildPageButton(
                  '4',
                  isSelected: current == 4,
                  onTap: () => controller.setPage(4),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '...',
                    style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                  ),
                ),
                _buildPageButton(
                  '$total',
                  isSelected: current == total,
                  onTap: () => controller.setPage(total),
                ),
                _buildPageButton(
                  '>',
                  isArrow: true,
                  enabled: current < total,
                  onTap: () => controller.nextPage(),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildPageButton(
    String text, {
    bool isSelected = false,
    bool isArrow = false,
    VoidCallback? onTap,
    bool enabled = true,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.4,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFF97316) : Colors.transparent,
            shape: BoxShape.circle,
            border: isSelected
                ? null
                : Border.all(color: const Color(0xFFE2E8F0)),
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }
}
