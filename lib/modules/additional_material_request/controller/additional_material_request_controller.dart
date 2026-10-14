import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/services/file_export_service.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../model/additional_material_request_model.dart';
import '../repository/additional_material_request_repository.dart';

class AdditionalMaterialRequestController extends GetxController {
  final AdditionalMaterialRequestRepository repository;

  AdditionalMaterialRequestController({required this.repository});

  final RxBool isLoading = false.obs;

  // Selected tab: 0 -> All Orders, 1 -> Mismatch Orders
  final RxInt selectedTab = 0.obs;

  // Project Name from routing parameters
  final RxString projectName = 'ABC Logistic Warehouse'.obs;

  // Search and Filter controls
  final RxString searchQuery = ''.obs;
  final RxString selectedStatusFilter = 'Select Order Status'.obs;
  final RxString selectedDateFilter = 'Date : 7 April 2026'.obs;

  // Pagination controls
  final RxInt rowsPerPage = 10.obs;
  final RxInt currentPage = 4.obs;
  final RxInt totalPages = 15.obs;

  // Lists
  final RxList<AllOrderItemModel> allOrders = <AllOrderItemModel>[].obs;
  final RxList<MismatchOrderItemModel> mismatchOrders =
      <MismatchOrderItemModel>[].obs;
  final RxList<MaterialInventoryItemModel> inventoryList =
      <MaterialInventoryItemModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    final navName = Get.parameters['name'];
    if (navName != null && navName.trim().isNotEmpty) {
      projectName.value = navName.trim();
    }
    loadData();
  }

  Future<void> loadData() async {
    isLoading.value = true;
    try {
      final fetchedAll = await repository.fetchAllOrders();
      final fetchedMismatch = await repository.fetchMismatchOrders();
      allOrders.assignAll(fetchedAll);
      mismatchOrders.assignAll(fetchedMismatch);
    } catch (_) {
      // Fallback handled in repository
    } finally {
      isLoading.value = false;
    }
  }

  // Filtered All Orders
  List<AllOrderItemModel> get filteredAllOrders {
    final query = searchQuery.value.trim().toLowerCase();
    final status = selectedStatusFilter.value;

    return allOrders.where((item) {
      final matchesQuery = query.isEmpty ||
          item.orderId.toLowerCase().contains(query) ||
          item.totalLength.toLowerCase().contains(query) ||
          item.status.toLowerCase().contains(query) ||
          item.orderDate.toLowerCase().contains(query);

      final matchesStatus = status == 'Select Order Status' ||
          status == 'All' ||
          item.status.toLowerCase() == status.toLowerCase();

      return matchesQuery && matchesStatus;
    }).toList();
  }

  // Filtered Mismatch Orders
  List<MismatchOrderItemModel> get filteredMismatchOrders {
    final query = searchQuery.value.trim().toLowerCase();
    final status = selectedStatusFilter.value;

    return mismatchOrders.where((item) {
      final matchesQuery = query.isEmpty ||
          item.orderId.toLowerCase().contains(query) ||
          item.materialName.toLowerCase().contains(query) ||
          item.status.toLowerCase().contains(query) ||
          item.orderDate.toLowerCase().contains(query);

      final matchesStatus = status == 'Select Order Status' ||
          status == 'All' ||
          item.status.toLowerCase() == status.toLowerCase();

      return matchesQuery && matchesStatus;
    }).toList();
  }

  void setTab(int index) {
    selectedTab.value = index;
    searchQuery.value = '';
    selectedStatusFilter.value = 'Select Order Status';
  }

  void setPage(int page) {
    if (page >= 1 && page <= totalPages.value) {
      currentPage.value = page;
    }
  }

  void prevPage() {
    if (currentPage.value > 1) {
      currentPage.value--;
    }
  }

  void nextPage() {
    if (currentPage.value < totalPages.value) {
      currentPage.value++;
    }
  }

  void setRowsPerPage(int val) {
    rowsPerPage.value = val;
  }

  void setStatusFilter(String val) {
    selectedStatusFilter.value = val;
  }

  void selectDate(BuildContext context) async {
    final now = DateTime(2026, 4, 7);
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2563EB),
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final months = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December'
      ];
      selectedDateFilter.value =
          'Date : ${picked.day} ${months[picked.month - 1]} ${picked.year}';
    }
  }

  void showOrderDetailsDialog(AllOrderItemModel item) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 480,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order Details: ${item.orderId}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.close, size: 20),
                    splashRadius: 20,
                  ),
                ],
              ),
              const Divider(height: 24),
              _buildDetailRow('Order ID', item.orderId),
              const SizedBox(height: 12),
              _buildDetailRow('Total Length', item.totalLength),
              const SizedBox(height: 12),
              _buildDetailRow('Quantity', '${item.quantity}'),
              const SizedBox(height: 12),
              _buildDetailRow('Order Date', item.orderDate),
              const SizedBox(height: 12),
              _buildDetailRow('Required Date', item.requiredDate),
              const SizedBox(height: 12),
              _buildDetailRow('Status', item.status),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: const Text(
                    'Close',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void showMismatchDetailsDialog(MismatchOrderItemModel item) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 480,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Mismatch Details: ${item.orderId}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.close, size: 20),
                    splashRadius: 20,
                  ),
                ],
              ),
              const Divider(height: 24),
              _buildDetailRow('Order ID', item.orderId),
              const SizedBox(height: 12),
              _buildDetailRow('Material Name', item.materialName),
              const SizedBox(height: 12),
              _buildDetailRow('Ordered Quantity', '${item.quantity}'),
              const SizedBox(height: 12),
              _buildDetailRow('Received Quantity', '${item.receivedQuantity}'),
              const SizedBox(height: 12),
              _buildDetailRow('Quantity Difference', '${item.quantityDifference}'),
              const SizedBox(height: 12),
              _buildDetailRow('Order Date', item.orderDate),
              const SizedBox(height: 12),
              _buildDetailRow('Status', item.status),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: const Text(
                    'Close',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  void toggleApprove(int index) {
    CommonSnackbar.showError(
      title: 'Approval unavailable',
      message: 'The reference application does not expose a material-request approval API.',
    );
  }

  Future<void> exportPdf() async {
    try {
      final bytes = await FileExportService.tablePdf(
        title: 'Material Inventory List',
        headers: const [
          'Material',
          'Category',
          'Quantity',
          'Updated',
          'Status',
        ],
        rows: inventoryList
            .map(
              (item) => [
                item.material.replaceAll('\n', ' '),
                item.category,
                item.qnt,
                item.updated,
                item.isApproved ? 'Approved' : 'Pending',
              ],
            )
            .toList(),
      );
      final savedPath = await FileExportService.savePdf(
        fileName: 'material_inventory_list',
        bytes: bytes,
      );
      CommonSnackbar.showSuccess(
        title: 'Export PDF',
        message: 'Saved: $savedPath',
      );
    } catch (error) {
      CommonSnackbar.showError(
        title: 'Export failed',
        message: error.toString(),
      );
    }
  }
}
