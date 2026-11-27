import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/widgets/common_loader.dart';
import '../../home/widgets/app_drawer.dart';
import '../../home/widgets/dashboard_app_bar.dart';
import '../controller/additional_material_request_controller.dart';
import '../model/additional_material_request_model.dart';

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

                // If a mismatch order is selected, show full Order Details View (Image 2)
                final selectedOrder = controller.selectedMismatchOrder.value;
                if (selectedOrder != null) {
                  return _buildMismatchOrderDetailsView(context, selectedOrder);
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

                      // Tabs Toolbar: Additional Material Request | Mismatch Orders
                      _buildTabsToolbar(),
                      const SizedBox(height: 16),

                      // Main Orders Card (Additional Material Request or Mismatch Orders)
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
                    ? '${controller.projectName.value} - Material Requests'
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
  // Tabs Bar: Additional Material Request | Mismatch Orders (Image 1)
  // ---------------------------------------------------------------------------
  Widget _buildTabsToolbar() {
    return Obx(() {
      final isAdditional = controller.selectedTab.value == 0;
      return Row(
        children: [
          _buildTabButton(
            title: 'Additional Material Request',
            isSelected: isAdditional,
            onTap: () => controller.setTab(0),
          ),
          const SizedBox(width: 12),
          _buildTabButton(
            title: 'Mismatch Orders',
            isSelected: !isAdditional,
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
  // Card 1: Additional Material Request / All Orders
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
                const SizedBox(width: 40),
              ],
            ),
          ),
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
                      Expanded(
                        flex: 3,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _buildStatusBadge(item.status),
                        ),
                      ),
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
          _buildPaginationFooter(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Card 2: Mismatch Orders (Image 1 Layout)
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
          // Header Row: Mismatch Orders List + Search & Date Filter (Exactly matching Image 1)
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
                    _buildDateFilter(context),
                  ],
                ),
              ],
            ),
          ),

          // Table Header (Matching Image 1: Order ID, Material Name, Quantity, Received Quantity, Quantity Difference ^, Date v, Status)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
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
                _buildTh('Date', flex: 3, sortable: true),
                _buildTh('Status', flex: 3),
                const SizedBox(width: 40),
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
                      // Date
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
                      // Status Badge (Red • Mismatch)
                      Expanded(
                        flex: 3,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _buildStatusBadge(item.status),
                        ),
                      ),
                      // Eye Action Icon -> Opens Order Details View (Image 2)
                      SizedBox(
                        width: 40,
                        child: IconButton(
                          icon: const Icon(
                            Icons.visibility_outlined,
                            size: 20,
                            color: Color(0xFF1E293B),
                          ),
                          onPressed: () =>
                              controller.openMismatchOrderDetails(item),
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
          _buildPaginationFooter(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Full Order Details View (Exact implementation of Image 2)
  // ---------------------------------------------------------------------------
  Widget _buildMismatchOrderDetailsView(
      BuildContext context, MismatchOrderItemModel order) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar with Back Button, Title & Subtitle
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: () => controller.closeMismatchOrderDetails(),
                icon:
                    const Icon(Icons.arrow_back, size: 16, color: Colors.white),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
              const SizedBox(width: 16),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order Details',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'View Complete information about this coil order.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Card 1: Top Order Overview Summary Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Order ID + Project Info
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.orderId,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        order.projectName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.jobId,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  height: 70,
                  child: VerticalDivider(color: Color(0xFFF1F5F9), width: 32),
                ),

                // Order Date & Assigned Employee
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              size: 16, color: Color(0xFF64748B)),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Order Date',
                                  style: TextStyle(
                                      fontSize: 11, color: Color(0xFF64748B))),
                              const SizedBox(height: 2),
                              Text(order.formattedDateTime,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1E293B))),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.person_outline,
                              size: 16, color: Color(0xFF64748B)),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Assigned Employee',
                                  style: TextStyle(
                                      fontSize: 11, color: Color(0xFF64748B))),
                              const SizedBox(height: 2),
                              Text(order.assignedEmployee,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1E293B))),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  height: 70,
                  child: VerticalDivider(color: Color(0xFFF1F5F9), width: 32),
                ),

                // Required Date & Order Status
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              size: 16, color: Color(0xFF64748B)),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Required Date',
                                  style: TextStyle(
                                      fontSize: 11, color: Color(0xFF64748B))),
                              const SizedBox(height: 2),
                              Text(order.requiredDate,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1E293B))),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Order Status',
                              style: TextStyle(
                                  fontSize: 11, color: Color(0xFF64748B))),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Text(
                              '• Mismatch Items',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Update Action Button
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: () =>
                          controller.openUpdateCalendarDialog(order),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                      ),
                      child: const Text(
                        'Update Calendar',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Card 2: Delivered Items Table
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child:
                          const Icon(Icons.add, color: Colors.white, size: 14),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Delivered Items',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(8),
                      topRight: Radius.circular(8),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                          flex: 2,
                          child: Text('Coil Type',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B)))),
                      Expanded(
                          flex: 2,
                          child: Text('Length',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B)))),
                      Expanded(
                          flex: 2,
                          child: Text('Quantity',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B)))),
                      Expanded(
                          flex: 2,
                          child: Text('Quantity Received',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B)))),
                      Expanded(
                          flex: 2,
                          child: Text('Delivery ID',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B)))),
                      Expanded(
                          flex: 2,
                          child: Text('Status',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B)))),
                      Expanded(
                          flex: 2,
                          child: Text('Delivery Date',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B)))),
                    ],
                  ),
                ),
                ...order.items.map((it) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFF1F5F9)),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                            flex: 2,
                            child: Text(it.displayName,
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF334155)))),
                        Expanded(
                            flex: 2,
                            child: Text(it.length,
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF334155)))),
                        Expanded(
                            flex: 2,
                            child: Text('${it.expectedQty}',
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF334155)))),
                        Expanded(
                            flex: 2,
                            child: Text('${it.receivedQty}',
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF334155)))),
                        Expanded(
                            flex: 2,
                            child: Text(it.deliveryId,
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF334155)))),
                        const Expanded(
                            flex: 2,
                            child: Text('Mismatch',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFEF4444)))),
                        Expanded(
                            flex: 2,
                            child: Text(it.deliveryDate,
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF64748B)))),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Bottom 3 Cards (Special Instruction, Attachments, Order Value Summary)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Special Instruction Card
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  constraints: const BoxConstraints(minHeight: 180),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.add,
                                color: Colors.white, size: 14),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Special Instruction',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        order.specialInstruction,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Attachments Card
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  constraints: const BoxConstraints(minHeight: 180),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.add,
                                color: Colors.white, size: 14),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Attachments',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (order.photos.isNotEmpty)
                        ...order.photos.map((p) => _buildAttachmentItem(p))
                      else ...[
                        _buildAttachmentItem(MismatchPhoto(
                            name: 'Purchase Order', size: '15.2 MB', url: '')),
                        const SizedBox(height: 10),
                        _buildAttachmentItem(MismatchPhoto(
                            name: 'Coil Specification',
                            size: '15.2 MB',
                            url: '')),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Order Value Summary Card
              Expanded(
                flex: 3,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  constraints: const BoxConstraints(minHeight: 180),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.add,
                                color: Colors.white, size: 14),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Order Value Summary',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B))),
                          Text(order.subtotal,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E293B))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Tax',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B))),
                          Text(order.tax,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E293B))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildAttachmentItem(MismatchPhoto photo) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.picture_as_pdf,
                color: Color(0xFFEF4444), size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  photo.name,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Text(
                  photo.size,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_downward,
                size: 16, color: Color(0xFF64748B)),
            onPressed: () => controller.downloadAttachment(photo),
            splashRadius: 16,
          ),
          IconButton(
            icon: const Icon(Icons.visibility_outlined,
                size: 16, color: Color(0xFF2563EB)),
            onPressed: () => controller.viewAttachment(photo),
            splashRadius: 16,
          ),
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
    } else if (lower == 'open') {
      bg = const Color(0xFFF59E0B);
    } else if (lower == 'in_review' || lower == 'in review') {
      bg = const Color(0xFF8B5CF6);
    } else if (lower == 'resolved') {
      bg = const Color(0xFF10B981);
    } else if (lower == 'closed') {
      bg = const Color(0xFF64748B);
    } else if (lower == 'cancelled') {
      bg = const Color(0xFFEF4444);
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

    final displayLabel = lower.contains('mismatch') ? 'Mismatch' : status;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        '• $displayLabel',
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
      final isAll = controller.selectedTab.value == 0;
      final currentVal = controller.selectedStatusFilter.value;
      final items = isAll
          ? const [
              'Select Order Status',
              'All',
              'pending',
              'quotation sent',
              'delivered',
              'new',
            ]
          : const [
              'Select Order Status',
              'All',
              'open',
              'in_review',
              'resolved',
              'closed',
              'cancelled',
            ];

      final effectiveVal =
          items.contains(currentVal) ? currentVal : 'Select Order Status';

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
            value: effectiveVal,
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
            items: items
                .map((val) => DropdownMenuItem(
                      value: val,
                      child: Text(val == 'Select Order Status' || val == 'All'
                          ? val
                          : val.toUpperCase()),
                    ))
                .toList(),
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
      final total = controller.totalPages;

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
                ...List.generate(total, (index) {
                  final p = index + 1;
                  if (total > 6) {
                    if (p != 1 &&
                        p != total &&
                        (p < current - 1 || p > current + 1)) {
                      if (p == current - 2 || p == current + 2) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2),
                          child: Text(
                            '...',
                            style: TextStyle(
                              fontSize: 10,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    }
                  }
                  return _buildPageButton(
                    '$p',
                    isSelected: current == p,
                    onTap: () => controller.setPage(p),
                  );
                }),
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
