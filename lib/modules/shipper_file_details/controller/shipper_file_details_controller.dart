import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/network/api_endpoints.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/services/shared_pref_service.dart';
import '../../../app/utils/app_constants.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../../comparison_result/controller/comparison_result_controller.dart';
import '../../shipper_files/repository/shipper_request_workflow_repository.dart';

class SalesOrderItemModel {
  final int qty;
  final String itemCode;
  final String description;
  final String length;
  final int weight;
  final String unitPrice;
  final String amount;
  SalesOrderItemModel({
    required this.qty,
    required this.itemCode,
    required this.description,
    required this.length,
    required this.weight,
    required this.unitPrice,
    required this.amount,
  });
}

class ShipperFileDetailsController extends GetxController {
  final ShipperRequestWorkflowRepository repository;
  ShipperFileDetailsController({required this.repository});

  final RxBool isLoading = false.obs;
  final RxList<SalesOrderItemModel> salesOrderItems =
      <SalesOrderItemModel>[].obs;
  final RxString status = 'Under Review'.obs;
  final RxString requestId = ''.obs;
  final RxString errorMessage = ''.obs;
  final RxString projectName = ''.obs;
  final RxString projectCode = ''.obs;
  final RxString leadId = ''.obs;
  final RxString vendorName = ''.obs;
  final RxString fileName = ''.obs;
  final RxString uploadedDate = ''.obs;
  final RxString fileUrl = ''.obs;
  final Rxn<Uint8List> pdfBytes = Rxn<Uint8List>();
  final RxBool isPdfLoading = false.obs;
  final RxString pdfError = ''.obs;
  final RxMap<String, dynamic> request = <String, dynamic>{}.obs;
  final RxMap<String, dynamic> document = <String, dynamic>{}.obs;

  final RxBool showEmbeddedView = true.obs;
  final RxDouble zoomScale = 1.0.obs;
  final RxInt currentPage = 1.obs;
  final RxInt totalPages = 1.obs;

  void toggleEmbeddedView() {
    showEmbeddedView.value = !showEmbeddedView.value;
    if (showEmbeddedView.value && pdfBytes.value == null) {
      loadPdfPreview();
    }
  }

  void zoomIn() {
    if (zoomScale.value < 2.0) {
      zoomScale.value = (zoomScale.value + 0.15).clamp(0.5, 2.0);
    }
  }

  void zoomOut() {
    if (zoomScale.value > 0.5) {
      zoomScale.value = (zoomScale.value - 0.15).clamp(0.5, 2.0);
    }
  }

  void resetZoom() {
    zoomScale.value = 1.0;
  }

  @override
  void onInit() {
    super.onInit();
    initOrUpdate();
  }

  @override
  void onReady() {
    super.onReady();
    initOrUpdate();
  }

  Future<void> initOrUpdate([String? incomingId]) async {
    final paramId = Get.parameters['id'];
    final argId = Get.arguments is Map
        ? Get.arguments['id']?.toString()
        : (Get.arguments is String ? Get.arguments as String : null);
    var targetId = (incomingId != null && incomingId.isNotEmpty)
        ? incomingId
        : ((paramId != null && paramId.isNotEmpty)
            ? paramId
            : (argId ?? ''));

    if (targetId.isEmpty) {
      if (Get.isRegistered<SharedPrefService>()) {
        final cached = Get.find<SharedPrefService>().getLastShipperRequestId();
        if (cached != null && cached.isNotEmpty) {
          targetId = cached;
        }
      }
    }

    if (targetId.isNotEmpty) {
      if (requestId.value != targetId || projectName.value.isEmpty || projectName.value == '-') {
        requestId.value = targetId;
        await loadSalesOrderDetails();
      }
    } else if (projectName.value.isEmpty || projectName.value == '-') {
      await loadSalesOrderDetails();
    }
  }

  Future<void> loadSalesOrderDetails() async {
    if (requestId.value.isEmpty) {
      if (Get.isRegistered<SharedPrefService>()) {
        final cached = Get.find<SharedPrefService>().getLastShipperRequestId();
        if (cached != null && cached.isNotEmpty) {
          requestId.value = cached;
        }
      }
    }

    if (requestId.value.isEmpty) {
      isLoading.value = true;
      errorMessage.value = '';
      try {
        final res = await repository.apiClient.get(ApiEndpoints.plantDashboard);
        final d = res.data;
        if (d is Map && d['data'] is Map) {
          final files = d['data']['recentShipperFiles'];
          if (files is List && files.isNotEmpty && files.first is Map) {
            final firstId = (files.first['requestId'] ?? files.first['_id'] ?? files.first['id'])?.toString() ?? '';
            if (firstId.isNotEmpty) {
              requestId.value = firstId;
            }
          }
        }
      } catch (_) {}
    }

    if (requestId.value.isEmpty) {
      isLoading.value = false;
      errorMessage.value = 'Shipper request id is missing.';
      return;
    }

    if (Get.isRegistered<SharedPrefService>()) {
      Get.find<SharedPrefService>().setLastShipperRequestId(requestId.value);
    }

    isLoading.value = true;
    errorMessage.value = '';
    try {
      final data = await repository.document(requestId.value);
      // The plant API returns this document as a flat object. Keep support for
      // the older nested shape as well, but never replace missing data with mocks.
      request.assignAll({...data, ..._map(data['request'])});
      document.assignAll({...data, ..._map(data['document'])});
      projectName.value = (data['projectName'] ?? request['projectName'] ?? '-')
          .toString();
      projectCode.value = (data['projectId'] ?? request['projectId'] ?? '-')
          .toString();
      leadId.value = (data['leadId'] ?? request['leadId'] ?? '').toString();
      vendorName.value = (data['vendorName'] ?? request['vendorName'] ?? '-')
          .toString();
      fileName.value = (data['fileName'] ?? document['fileName'] ?? '-')
          .toString();
      uploadedDate.value = _date(
        data['uploadedDate'] ?? document['uploadedDate'],
      );
      fileUrl.value = _extractFileUrl(data, document, request);
      pdfBytes.value = null;
      status.value = _title(
        data['fileStatus'] ??
            request['status'] ??
            document['status'] ??
            'under_review',
      );
      final rawItems =
          data['items'] ??
          data['lineItems'] ??
          document['items'] ??
          document['lineItems'] ??
          request['items'];
      final items = rawItems is List ? rawItems : const [];
      salesOrderItems.assignAll(
        items.whereType<Map>().map(
          (item) => SalesOrderItemModel(
            qty: _int(item['qty'] ?? item['quantity']),
            itemCode: (item['itemCode'] ?? item['partNumber'] ?? '').toString(),
            description: (item['description'] ?? '').toString(),
            length: (item['length'] ?? '').toString(),
            weight: _int(item['weight']),
            unitPrice: _money(item['unitPrice'] ?? item['rate']),
            amount: _money(item['amount'] ?? item['total']),
          ),
        ),
      );
      if (fileUrl.value.isNotEmpty) {
        await loadPdfPreview();
      }
    } catch (error) {
      salesOrderItems.clear();
      errorMessage.value = error.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> downloadFile() async {
    try {
      if (pdfBytes.value != null) {
        await Printing.sharePdf(
          bytes: pdfBytes.value!,
          filename: fileName.value.isNotEmpty
              ? fileName.value
              : 'shipper_file.pdf',
        );
        return;
      }
      if (fileUrl.value.isNotEmpty) {
        await loadPdfPreview(refreshMetadata: true);
        if (pdfBytes.value != null) {
          await Printing.sharePdf(
            bytes: pdfBytes.value!,
            filename: fileName.value.isNotEmpty
                ? fileName.value
                : 'shipper_file.pdf',
          );
          return;
        }
        await openFileExternal();
      }
    } catch (e) {
      CommonSnackbar.showError(title: 'Download failed', message: e.toString());
    }
  }

  Future<void> openFileExternal() async {
    final raw = fileUrl.value.trim();
    if (raw.isEmpty) {
      CommonSnackbar.showError(
        title: 'Unavailable',
        message: 'No file URL available to open.',
      );
      return;
    }
    var target = raw;
    if (!target.startsWith('http://') && !target.startsWith('https://')) {
      final origin = AppConstants.serverOrigin;
      target = target.startsWith('/') ? '$origin$target' : '$origin/$target';
    }
    final uri = Uri.tryParse(target);
    if (uri != null && uri.hasScheme) {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        CommonSnackbar.showError(
          title: 'Unable to open',
          message: 'Could not launch URL externally.',
        );
      }
    }
  }

  void openOrderVerificationDialog() => Get.toNamed(
    AppRoutes.orderVerification,
    parameters: {
      'id': requestId.value,
      if (leadId.value.isNotEmpty) 'projectId': leadId.value,
    },
  );

  void openComparisonResult() {
    final id = requestId.value.trim();
    if (id.isNotEmpty) {
      if (Get.isRegistered<ComparisonResultController>()) {
        Get.find<ComparisonResultController>().updateRequestIdAndReload(id);
      }
      Get.toNamed(
        AppRoutes.comparisonResult,
        parameters: {'id': id},
      );
    }
  }

  Future<void> openFile() async {
    showEmbeddedView.value = true;
    if (pdfBytes.value == null) await loadPdfPreview();
  }

  Future<void> loadPdfPreview({bool refreshMetadata = false}) async {
    if (refreshMetadata && requestId.value.isNotEmpty) {
      try {
        final freshData = await repository.document(requestId.value);
        final freshDoc = _map(freshData['document']);
        final freshReq = _map(freshData['request']);
        final freshUrl = _extractFileUrl(freshData, freshDoc, freshReq);
        if (freshUrl.isNotEmpty) {
          fileUrl.value = freshUrl;
        }
      } catch (_) {}
    }

    var url = fileUrl.value.trim();
    if (url.isEmpty) {
      pdfError.value = 'Shipper file URL was not returned by the server.';
      return;
    }
    isPdfLoading.value = true;
    pdfError.value = '';

    // If relative path, prepend backend base origin
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      final origin = AppConstants.serverOrigin;
      url = url.startsWith('/') ? '$origin$url' : '$origin/$url';
    }

    final token = Get.isRegistered<SharedPrefService>()
        ? Get.find<SharedPrefService>().getToken()
        : null;

    final isBackendHost = url.contains(AppConstants.serverOrigin) ||
        url.contains('flyweistechnology') ||
        url.contains('mr-storage-backend') ||
        url.contains('/api/');

    List<int>? fileBytes;
    dynamic lastError;

    // Strategy 1: If on backend host, use Authorization Bearer token
    if (isBackendHost) {
      try {
        final response = await Dio().get<List<int>>(
          url,
          options: Options(
            responseType: ResponseType.bytes,
            headers: {
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
          ),
        );
        fileBytes = response.data;
      } catch (e) {
        lastError = e;
      }
    } else {
      // Strategy 2: For external hosts (e.g. AWS S3), call without Auth headers first
      try {
        final response = await Dio().get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
        );
        fileBytes = response.data;
      } catch (e) {
        lastError = e;
        // Strategy 2b: If external host rejected without auth, try with Bearer token
        if (e is DioException &&
            (e.response?.statusCode == 401 || e.response?.statusCode == 403) &&
            token != null &&
            token.isNotEmpty) {
          try {
            final authResponse = await Dio().get<List<int>>(
              url,
              options: Options(
                responseType: ResponseType.bytes,
                headers: {'Authorization': 'Bearer $token'},
              ),
            );
            fileBytes = authResponse.data;
            lastError = null;
          } catch (_) {}
        }
      }
    }

    if (fileBytes != null && fileBytes.isNotEmpty) {
      final bytes = Uint8List.fromList(fileBytes);
      final isPdf = bytes.length >= 4 &&
          bytes[0] == 0x25 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x44 &&
          bytes[3] == 0x46; // %PDF
      if (!isPdf) {
        pdfBytes.value = null;
        pdfError.value = 'The uploaded file is not a valid PDF document.';
      } else {
        pdfBytes.value = bytes;
        pdfError.value = '';
      }
      isPdfLoading.value = false;
      return;
    }

    pdfBytes.value = null;
    if (lastError is DioException) {
      final statusCode = lastError.response?.statusCode;
      String? serverMsg;
      try {
        final rawData = lastError.response?.data;
        if (rawData is List<int>) {
          final decoded = utf8.decode(rawData);
          if (decoded.contains('Request has expired')) {
            serverMsg =
                'The cloud storage link has expired (uploaded on $uploadedDate).';
          } else if (decoded.contains('AccessDenied')) {
            serverMsg =
                'Access was denied by the storage provider (bucket is private or access expired).';
          }
        }
      } catch (_) {}

      if (statusCode == 403) {
        pdfError.value = serverMsg ??
            'Storage server returned 403 Forbidden. The file link may have expired or requires refreshed permissions from the server.';
      } else if (statusCode == 404) {
        pdfError.value = 'The shipper PDF file was not found (HTTP 404).';
      } else {
        pdfError.value =
            'Unable to load the uploaded shipper PDF: ${lastError.message ?? lastError.toString()}';
      }
    } else {
      pdfError.value =
          'Unable to load the uploaded shipper PDF: ${lastError ?? 'Unknown error'}';
    }
    isPdfLoading.value = false;
  }

  String _extractFileUrl(
    Map<String, dynamic> data,
    Map<String, dynamic> doc,
    Map<String, dynamic> req,
  ) {
    const keys = [
      'signedUrl',
      'downloadUrl',
      'presignedUrl',
      'url',
      'fileUrl',
      'pdfUrl',
      'documentUrl',
      'file_url',
      'signed_url',
    ];
    for (final map in [data, doc, req]) {
      for (final key in keys) {
        final val = map[key]?.toString().trim();
        if (val != null && val.isNotEmpty && val != 'null') {
          return val;
        }
      }
    }
    return '';
  }

  Future<void> startLoadPlanning() async {
    isLoading.value = true;
    try {
      final existingPlanId = await _existingBundlePlanId();
      // Web starts at Item Analysis. Bundle generation is an explicit action
      // inside that step, so opening this flow must not create duplicates.
      _openLoadPlanning(existingPlanId);
    } catch (error) {
      final message = error.toString().toLowerCase();
      if (message.contains('bundle plan already exists')) {
        final existingPlanId = await _existingBundlePlanId();
        if (existingPlanId.isNotEmpty) {
          _openLoadPlanning(existingPlanId);
          return;
        }
      }
      CommonSnackbar.showError(
        title: 'Unable to generate bundle plan',
        message: error.toString(),
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<String> _existingBundlePlanId() async {
    if (leadId.value.isEmpty) return '';
    try {
      return _bundlePlanId(await repository.projectBundlePlan(leadId.value));
    } catch (_) {
      return '';
    }
  }

  String _bundlePlanId(Map<String, dynamic> data) {
    final plan = _map(data['bundlePlan']);
    return (data['bundlePlanId'] ??
            data['_id'] ??
            plan['bundlePlanId'] ??
            plan['_id'] ??
            '')
        .toString();
  }

  void _openLoadPlanning(String bundlePlanId) {
    Get.toNamed(
      AppRoutes.projectLoadPlanning,
      parameters: {
        'id': leadId.value,
        'requestId': requestId.value,
        'name': projectName.value,
        'projectCode': projectCode.value,
        'vendorName': vendorName.value,
        'fileName': fileName.value,
        'fileUrl': fileUrl.value,
        'bundlePlanId': bundlePlanId,
      },
    );
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : {};
  int _int(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  String _money(dynamic value) => value == null ? r'$0' : '\$$value';
  String _title(dynamic value) => (value ?? '')
      .toString()
      .replaceAll('_', ' ')
      .split(' ')
      .where((e) => e.isNotEmpty)
      .map((e) => '${e[0].toUpperCase()}${e.substring(1)}')
      .join(' ');

  String _date(dynamic value) {
    final date = DateTime.tryParse((value ?? '').toString())?.toLocal();
    if (date == null) return '-';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }
}
