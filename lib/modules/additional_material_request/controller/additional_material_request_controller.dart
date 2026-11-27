import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/services/file_export_service.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/utils/app_logger.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../model/additional_material_request_model.dart';
import '../repository/additional_material_request_repository.dart';
import '../widgets/update_calendar_dialog.dart';

class AdditionalMaterialRequestController extends GetxController {
  final AdditionalMaterialRequestRepository repository;

  AdditionalMaterialRequestController({required this.repository});

  final RxBool isLoading = false.obs;
  final RxBool isUpdatingStatus = false.obs;

  // Selected tab: 0 -> Additional Material Request, 1 -> Mismatch Orders
  final RxInt selectedTab = 1.obs;

  // Selected Mismatch Order for full Order Details view
  final Rx<MismatchOrderItemModel?> selectedMismatchOrder =
      Rx<MismatchOrderItemModel?>(null);

  // Project details from routing parameters
  final RxString leadId = ''.obs;
  final RxString projectName = 'ABC Logistic Warehouse'.obs;

  // Search and Filter controls
  final RxString searchQuery = ''.obs;
  final RxString selectedStatusFilter = 'Select Order Status'.obs;
  final RxString selectedDateFilter = 'Date : 7 April 2026'.obs;

  // Pagination controls
  final RxInt rowsPerPage = 10.obs;
  final RxInt currentPage = 1.obs;
  final RxInt totalAllOrders = 0.obs;
  final RxInt totalMismatchOrders = 0.obs;

  int get totalPages {
    final count = selectedTab.value == 0
        ? (totalAllOrders.value > 0 ? totalAllOrders.value : allOrders.length)
        : (totalMismatchOrders.value > 0
            ? totalMismatchOrders.value
            : mismatchOrders.length);
    final pages = (count / rowsPerPage.value).ceil();
    return pages > 0 ? pages : 1;
  }

  // Lists
  final RxList<AllOrderItemModel> allOrders = <AllOrderItemModel>[].obs;
  final RxList<AdditionalMaterialRequestModel> additionalRequests =
      <AdditionalMaterialRequestModel>[].obs;
  final RxList<MismatchOrderItemModel> mismatchOrders =
      <MismatchOrderItemModel>[].obs;
  final RxList<MaterialInventoryItemModel> inventoryList =
      <MaterialInventoryItemModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    final pId = Get.parameters['id'] ??
        Get.parameters['leadId'] ??
        Get.parameters['projectId'];
    if (pId != null && pId.trim().isNotEmpty) {
      leadId.value = pId.trim();
    }

    final navName = Get.parameters['name'];
    if (navName != null && navName.trim().isNotEmpty) {
      projectName.value = navName.trim();
    }

    loadData();
  }

  Future<void> loadData() async {
    isLoading.value = true;
    try {
      if (leadId.value.isNotEmpty) {
        // Fetch live data from backend APIs
        try {
          final reqResult = await repository.fetchAdditionalMaterialRequests(
            leadId: leadId.value,
            page: currentPage.value,
            limit: rowsPerPage.value,
          );
          additionalRequests.assignAll(reqResult.requests);
          allOrders.assignAll(
            reqResult.requests.map((r) => AllOrderItemModel.fromRequest(r)).toList(),
          );
          totalAllOrders.value = reqResult.total;
        } catch (e) {
          AppLogger.warning('Could not load additional material requests: $e');
        }

        try {
          final filterStatus = selectedStatusFilter.value;
          final statusQuery = (filterStatus != 'Select Order Status' &&
                  filterStatus != 'All')
              ? filterStatus.toLowerCase()
              : null;

          final misResult = await repository.fetchMismatchOrders(
            leadId: leadId.value,
            page: currentPage.value,
            limit: rowsPerPage.value,
            status: statusQuery,
          );
          mismatchOrders.assignAll(misResult.orders);
          totalMismatchOrders.value = misResult.total;
        } catch (e) {
          AppLogger.warning('Could not load mismatch orders: $e');
        }
      } else {
        // Fallback demo/mock data if opened without project parameters
        _loadFallbackData();
      }
    } finally {
      isLoading.value = false;
    }
  }

  void _loadFallbackData() {
    allOrders.assignAll([
      AllOrderItemModel(
        orderId: 'MR-2026-0042',
        totalLength: '26ga Panel (120 ft)',
        quantity: 120,
        orderDate: '10/10/2026',
        requiredDate: 'MEDIUM',
        status: 'pending',
      ),
      AllOrderItemModel(
        orderId: 'CO-ORD-876',
        totalLength: 'Purlin 8in (300 ft)',
        quantity: 300,
        orderDate: '21/01/2026',
        requiredDate: 'HIGH',
        status: 'quotation sent',
      ),
    ]);

    mismatchOrders.assignAll([
      MismatchOrderItemModel(
        mismatchId: 'CO-ORD-876-1',
        mismatchOrderId: 'CO-ORD-876',
        status: 'Mismatch',
        reason: 'Steel Panels',
        notes:
            'Please ensure the coils are packed with edge protectors and waterproof wrapping label each coil with heat number and project code.',
        projectName: 'ABC Logistics Warehouse',
        jobId: 'PRJ-2026-014',
        createdAt: '2024-01-21T10:30:00.000Z',
        items: [
          MismatchItemDetail(
            itemId: '1',
            partCode: 'Black 26 ga',
            description: 'Steel Panels',
            expectedQty: 12,
            receivedQty: 10,
            status: 'Mismatch',
            length: '24 ft',
            deliveryId: 'DEL-001',
            deliveryDate: '12 April 2026',
          ),
        ],
        photos: [
          MismatchPhoto(name: 'Purchase Order', url: '', size: '15.2 MB'),
          MismatchPhoto(name: 'Coil Specification', url: '', size: '15.2 MB'),
        ],
      ),
      MismatchOrderItemModel(
        mismatchId: 'CO-ORD-876-2',
        mismatchOrderId: 'CO-ORD-876',
        status: 'Mismatch',
        reason: 'Steel Panels',
        notes:
            'Please ensure the coils are packed with edge protectors and waterproof wrapping label each coil with heat number and project code.',
        projectName: 'ABC Logistics Warehouse',
        jobId: 'PRJ-2026-014',
        createdAt: '2024-01-21T10:30:00.000Z',
        items: [
          MismatchItemDetail(
            itemId: '2',
            partCode: 'Black 26 ga',
            description: 'Steel Panels',
            expectedQty: 11,
            receivedQty: 10,
            status: 'Mismatch',
            length: '24 ft',
            deliveryId: 'DEL-001',
            deliveryDate: '12 April 2026',
          ),
        ],
        photos: [
          MismatchPhoto(name: 'Purchase Order', url: '', size: '15.2 MB'),
          MismatchPhoto(name: 'Coil Specification', url: '', size: '15.2 MB'),
        ],
      ),
    ]);
  }

  void openMismatchOrderDetails(MismatchOrderItemModel item) {
    selectedMismatchOrder.value = item;
  }

  void closeMismatchOrderDetails() {
    selectedMismatchOrder.value = null;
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
          item.orderDate.toLowerCase().contains(query) ||
          item.customerName.toLowerCase().contains(query);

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
          item.orderDate.toLowerCase().contains(query) ||
          item.bundleNo.toLowerCase().contains(query) ||
          item.reason.toLowerCase().contains(query);

      final matchesStatus = status == 'Select Order Status' ||
          status == 'All' ||
          item.status.toLowerCase() == status.toLowerCase() ||
          (status == 'Mismatch' && item.status.isNotEmpty);

      return matchesQuery && matchesStatus;
    }).toList();
  }

  void setTab(int index) {
    selectedTab.value = index;
    searchQuery.value = '';
    selectedStatusFilter.value = 'Select Order Status';
    currentPage.value = 1;
  }

  void setPage(int page) {
    if (page >= 1 && page <= totalPages) {
      currentPage.value = page;
      if (leadId.value.isNotEmpty) {
        loadData();
      }
    }
  }

  void prevPage() {
    if (currentPage.value > 1) {
      currentPage.value--;
      if (leadId.value.isNotEmpty) {
        loadData();
      }
    }
  }

  void nextPage() {
    if (currentPage.value < totalPages) {
      currentPage.value++;
      if (leadId.value.isNotEmpty) {
        loadData();
      }
    }
  }

  void setRowsPerPage(int val) {
    rowsPerPage.value = val;
    currentPage.value = 1;
    if (leadId.value.isNotEmpty) {
      loadData();
    }
  }

  void setStatusFilter(String val) {
    selectedStatusFilter.value = val;
    if (leadId.value.isNotEmpty) {
      currentPage.value = 1;
      loadData();
    }
  }

  void selectDate(BuildContext context) async {
    final now = DateTime.now();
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

  /// Update mismatch order status API call
  Future<void> updateMismatchStatus({
    required String mismatchId,
    required String status,
    String? actionNotes,
  }) async {
    if (mismatchId.isEmpty) {
      CommonSnackbar.showError(
        title: 'Error',
        message: 'Invalid Mismatch Order ID.',
      );
      return;
    }

    try {
      isUpdatingStatus.value = true;
      await repository.updateMismatchOrderStatus(
        mismatchId: mismatchId,
        status: status,
        actionNotes: actionNotes,
      );

      // Update in memory
      final idx = mismatchOrders.indexWhere((o) => o.mismatchId == mismatchId);
      if (idx != -1) {
        mismatchOrders[idx] = mismatchOrders[idx].copyWith(
          status: status,
          actionNotes: actionNotes,
        );
        mismatchOrders.refresh();
      }

      Get.back(); // Close dialog
      CommonSnackbar.showSuccess(
        title: 'Status Updated',
        message: 'Mismatch order status set to ${status.toUpperCase()}.',
      );
    } catch (e) {
      CommonSnackbar.showError(
        title: 'Update Failed',
        message: e.toString(),
      );
    } finally {
      isUpdatingStatus.value = false;
    }
  }

  /// Submit calendar update to backend and update local model state
  Future<void> submitUpdateCalendar({
    required String mismatchId,
    required String deliveryDate,
    required String vendor,
    required String freight,
    required String notes,
  }) async {
    isUpdatingStatus.value = true;
    try {
      final targetId = mismatchId.isNotEmpty
          ? mismatchId
          : (selectedMismatchOrder.value?.mismatchId.isNotEmpty == true
              ? selectedMismatchOrder.value!.mismatchId
              : (selectedMismatchOrder.value?.mismatchOrderId ?? ''));

      final notesSuffix = notes.isNotEmpty ? ' | Notes: $notes' : '';
      final combinedNotes =
          'Delivery: $deliveryDate | Vendor: $vendor | Freight: $freight$notesSuffix';

      if (targetId.isNotEmpty && !targetId.startsWith('CO-ORD-')) {
        await repository.updateMismatchOrderStatus(
          mismatchId: targetId,
          status: 'in_review',
          actionNotes: combinedNotes,
          deliveryDate: deliveryDate,
          vendor: vendor,
          freight: freight,
          notes: notes,
        );
      } else {
        AppLogger.info('Mock/Local mode: updated calendar locally for $targetId');
      }

      // Update active selected mismatch order
      if (selectedMismatchOrder.value != null &&
          (selectedMismatchOrder.value!.mismatchId == targetId ||
              selectedMismatchOrder.value!.mismatchOrderId == targetId ||
              mismatchId.isEmpty)) {
        selectedMismatchOrder.value = selectedMismatchOrder.value!.copyWith(
          actionNotes: combinedNotes,
          requiredDate: deliveryDate,
          specialInstruction: notes.isNotEmpty
              ? notes
              : selectedMismatchOrder.value!.specialInstruction,
        );
        selectedMismatchOrder.refresh();
      }

      // Also update in list
      final idx = mismatchOrders.indexWhere((o) =>
          o.mismatchId == targetId || o.mismatchOrderId == targetId);
      if (idx != -1) {
        mismatchOrders[idx] = mismatchOrders[idx].copyWith(
          actionNotes: combinedNotes,
          requiredDate: deliveryDate,
          specialInstruction: notes.isNotEmpty
              ? notes
              : mismatchOrders[idx].specialInstruction,
        );
        mismatchOrders.refresh();
      }

      Get.back(); // close dialog
      CommonSnackbar.showSuccess(
        title: 'Calendar Updated',
        message: 'Delivery schedule updated to $deliveryDate successfully.',
      );
    } catch (e) {
      CommonSnackbar.showError(
        title: 'Update Failed',
        message: e.toString(),
      );
    } finally {
      isUpdatingStatus.value = false;
    }
  }

  void openUpdateCalendarDialog(MismatchOrderItemModel order) {
    Get.dialog(UpdateCalendarDialog(order: order));
  }

  Future<void> downloadAttachment(MismatchPhoto photo) async {
    if (photo.url.isNotEmpty && photo.url.startsWith('http')) {
      final uri = Uri.tryParse(photo.url);
      if (uri != null) {
        final launched =
            await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (launched) return;
      }
    }

    try {
      final bytes = await FileExportService.tablePdf(
        title: photo.name.isNotEmpty ? photo.name : 'Attachment Document',
        headers: const ['Field', 'Details'],
        rows: [
          ['Document Name', photo.name],
          ['File Size', photo.size],
          ['Order ID', selectedMismatchOrder.value?.orderId ?? ''],
          ['Project', selectedMismatchOrder.value?.projectName ?? ''],
          ['Downloaded At', DateTime.now().toString()],
        ],
      );
      final fileName = photo.name.replaceAll(' ', '_').toLowerCase();
      final saved =
          await FileExportService.savePdf(fileName: fileName, bytes: bytes);
      CommonSnackbar.showSuccess(
        title: 'Download complete',
        message: 'Saved: $saved',
      );
    } catch (e) {
      CommonSnackbar.showError(title: 'Download failed', message: e.toString());
    }
  }

  void viewAttachment(MismatchPhoto photo) {
    if (photo.url.isNotEmpty &&
        (photo.url.endsWith('.jpg') ||
            photo.url.endsWith('.png') ||
            photo.url.endsWith('.jpeg'))) {
      _showFullImageDialog(photo.url);
      return;
    }

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 420,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    photo.name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
              const Divider(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.picture_as_pdf,
                        color: Color(0xFFEF4444), size: 48),
                    const SizedBox(height: 10),
                    Text(
                      photo.name,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      photo.size,
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  Get.back();
                  downloadAttachment(photo);
                },
                icon: const Icon(Icons.arrow_downward, size: 16),
                label: const Text('Download Document'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  minimumSize: const Size(double.infinity, 42),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Dialog: All Orders / Additional Material Request Details
  // ---------------------------------------------------------------------------
  void showOrderDetailsDialog(AllOrderItemModel item) {
    final raw = item.rawRequest;

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 550,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Request Details: ${item.orderId}',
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
                _buildDetailRow('Request ID', item.orderId),
                if (item.customerName.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _buildDetailRow('Customer Name', item.customerName),
                ],
                if (raw?.requestedByCustomer?.email != null &&
                    raw!.requestedByCustomer!.email.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _buildDetailRow(
                      'Customer Email', raw.requestedByCustomer!.email),
                ],
                const SizedBox(height: 10),
                _buildDetailRow('Order / Request Date', item.orderDate),
                const SizedBox(height: 10),
                _buildDetailRow('Priority', item.priority),
                const SizedBox(height: 10),
                _buildDetailRow('Status', item.status.toUpperCase()),
                const SizedBox(height: 20),
                const Text(
                  'Requested Items',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: const BoxDecoration(
                          color: Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(8),
                            topRight: Radius.circular(8),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                'Item Name',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Quantity',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Unit',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Delivery Status',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            item.totalLength,
                            style: const TextStyle(
                                fontSize: 13, color: Color(0xFF334155)),
                          ),
                        )
                      else
                        ...item.items.map(
                          (it) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(color: Color(0xFFF1F5F9)),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    it.name,
                                    style: const TextStyle(
                                        fontSize: 12, color: Color(0xFF1E293B)),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    '${it.quantity}',
                                    style: const TextStyle(
                                        fontSize: 12, color: Color(0xFF1E293B)),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    it.unit.isNotEmpty ? it.unit : '-',
                                    style: const TextStyle(
                                        fontSize: 12, color: Color(0xFF64748B)),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    it.deliveryStatus,
                                    style: const TextStyle(
                                        fontSize: 12, color: Color(0xFF64748B)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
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
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Dialog: Mismatch Order Details + Status Update Action
  // ---------------------------------------------------------------------------
  void showMismatchDetailsDialog(MismatchOrderItemModel item) {
    final statusRx = item.status.toLowerCase().obs;
    final notesController = TextEditingController(text: item.actionNotes);

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 620,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Mismatch Order: ${item.orderId}',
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
                const Divider(height: 20),
                _buildDetailRow('Mismatch Order ID', item.orderId),
                if (item.bundleNo.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildDetailRow('Bundle Number', item.bundleNo),
                ],
                if (item.reason.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildDetailRow('Reason', item.reason),
                ],
                if (item.notes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildDetailRow('Notes', item.notes),
                ],
                if (item.reportedBy?.name != null &&
                    item.reportedBy!.name.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildDetailRow('Reported By',
                      '${item.reportedBy!.name} (${item.reportedBy!.email})'),
                ],
                const SizedBox(height: 8),
                _buildDetailRow('Reported Date', item.orderDate),
                const SizedBox(height: 16),

                // Line Items Breakdown
                const Text(
                  'Item Breakdown',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: const BoxDecoration(
                          color: Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(8),
                            topRight: Radius.circular(8),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                'Part / Description',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Expected',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Received',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF475569),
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
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(item.materialName,
                                  style: const TextStyle(fontSize: 12)),
                              Text(
                                  'Exp: ${item.quantity} | Rec: ${item.receivedQuantity}',
                                  style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                        )
                      else
                        ...item.items.map(
                          (it) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(color: Color(0xFFF1F5F9)),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (it.partCode.isNotEmpty)
                                        Text(
                                          it.partCode,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1E293B),
                                          ),
                                        ),
                                      Text(
                                        it.description.isNotEmpty
                                            ? it.description
                                            : '-',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    '${it.expectedQty}',
                                    style: const TextStyle(
                                        fontSize: 11, color: Color(0xFF1E293B)),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    '${it.receivedQty}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFEF4444)),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    it.status.isNotEmpty ? it.status : '-',
                                    style: const TextStyle(
                                        fontSize: 11, color: Color(0xFF64748B)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Photos Section
                if (item.photos.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Photos',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 80,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: item.photos.length,
                      separatorBuilder: (context, index) => const SizedBox(width: 8),
                      itemBuilder: (context, pIdx) {
                        final photo = item.photos[pIdx];
                        return InkWell(
                          onTap: () => _showFullImageDialog(photo.url),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(
                              photo.url,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                width: 80,
                                height: 80,
                                color: const Color(0xFFE2E8F0),
                                child: const Icon(Icons.broken_image,
                                    size: 24, color: Color(0xFF94A3B8)),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 20),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // Plant Action: Update Status Section
                const Text(
                  'Update Status & Action Notes',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text(
                      'Status: ',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(width: 8),
                    Obx(() {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: [
                              'open',
                              'in_review',
                              'resolved',
                              'closed',
                              'cancelled'
                            ].contains(statusRx.value)
                                ? statusRx.value
                                : 'open',
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF1E293B)),
                            onChanged: (v) {
                              if (v != null) statusRx.value = v;
                            },
                            items: const [
                              DropdownMenuItem(value: 'open', child: Text('Open')),
                              DropdownMenuItem(
                                  value: 'in_review', child: Text('In Review')),
                              DropdownMenuItem(
                                  value: 'resolved', child: Text('Resolved')),
                              DropdownMenuItem(
                                  value: 'closed', child: Text('Closed')),
                              DropdownMenuItem(
                                  value: 'cancelled', child: Text('Cancelled')),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 12),
                  decoration: InputDecoration(
                    labelText: 'Action Notes',
                    hintText: 'e.g., Requested photos from site; checking inventory.',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.all(10),
                  ),
                ),
                const SizedBox(height: 20),

                // Actions Footer
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Get.back(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    Obx(() {
                      return ElevatedButton(
                        onPressed: isUpdatingStatus.value
                            ? null
                            : () => updateMismatchStatus(
                                  mismatchId: item.mismatchId,
                                  status: statusRx.value,
                                  actionNotes: notesController.text.trim(),
                                ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                        ),
                        child: isUpdatingStatus.value
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Save Status',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showFullImageDialog(String url) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                url,
                fit: BoxFit.contain,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              onPressed: () => Get.back(),
            ),
          ],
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
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  void toggleApprove(int index) {
    CommonSnackbar.showError(
      title: 'Approval unavailable',
      message:
          'The reference application does not expose a material-request approval API.',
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
