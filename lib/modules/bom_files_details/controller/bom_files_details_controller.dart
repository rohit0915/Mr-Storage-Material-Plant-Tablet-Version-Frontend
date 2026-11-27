import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:file_saver/file_saver.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/services/file_export_service.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../../../app/services/plant_socket_service.dart';
import '../model/bom_files_details_model.dart';
import '../model/bom_document_mapper.dart';
import '../repository/bom_files_details_repository.dart';
import '../../project_details/controller/project_details_controller.dart';

import '../../project_details/widgets/upload_bom_dialog.dart';

class BomFilesDetailsController extends GetxController {
  final BomFilesDetailsRepository repository;
  BomFilesDetailsController({required this.repository});
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  final Rx<BomSummaryModel?> summary = Rx<BomSummaryModel?>(null);
  final Rx<MissingItemCostSummaryModel?> missingSummary =
      Rx<MissingItemCostSummaryModel?>(null);
  final RxList<BomItemModel> bomItems = <BomItemModel>[].obs;
  final RxMap<String, List<BomItemModel>> groupedBomItems =
      <String, List<BomItemModel>>{}.obs;

  final RxString projectId = ''.obs;
  final RxString projectName = ''.obs;
  final RxString bomId = ''.obs;
  final RxString date = ''.obs;
  final RxString jobId = ''.obs;
  final RxString customerName = ''.obs;
  final RxString totalCost = ''.obs;
  final RxString sourceFileUrl = ''.obs;
  final RxString buildingName = ''.obs;
  final RxInt selectedTabIndex = 0.obs;
  final RxInt pricedItems = 0.obs;
  final RxString buildingId = ''.obs;
  final RxBool isConfirmed = false.obs;
  final RxBool isConfirming = false.obs;
  final RxInt currentPage = 1.obs;
  final RxInt rowsPerPage = 50.obs;
  final RxInt totalEntries = 0.obs;
  StreamSubscription<PlantSocketEvent>? _socketSubscription;

  int get totalPages =>
      (totalEntries.value / rowsPerPage.value).ceil().clamp(1, 999);

  static const filters = ['all', 'unpriced', 'bom_priced', 'frames', 'matched'];

  final RxInt qtyTotal = 0.obs;
  final RxDouble totalTons = 0.0.obs;
  final RxDouble totalWeightLbs = 0.0.obs;
  final RxDouble totalCostAmount = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    loadBomData();
    if (Get.isRegistered<PlantSocketService>()) {
      _socketSubscription = Get.find<PlantSocketService>().listenFor(
        {
          'bom_extraction_complete',
          'bom_extraction_failed',
          'bom_review_complete',
          'bom_confirmed',
          'bom_job_updated',
        },
        (event) {
          loadBomData();
        },
      );
    }
  }

  @override
  void onClose() {
    _socketSubscription?.cancel();
    super.onClose();
  }

  Future<void> loadBomData() async {
    isLoading.value = true;
    errorMessage.value = '';
    final id = Get.parameters['id'] ?? '';
    projectId.value = Get.parameters['projectId'] ?? '';
    buildingName.value = Get.parameters['buildingName'] ?? '';

    try {
      if (Get.parameters['mode'] == 'consolidated') {
        final leadId = projectId.value.isNotEmpty ? projectId.value : id;
        if (leadId.isEmpty) throw Exception('Project id is missing.');
        final data = await repository.fetch(leadId);
        _applyConsolidatedData(data, leadId);
      } else if (id.isNotEmpty) {
        final data = await repository.fetchJob(
          id,
          filter: filters[selectedTabIndex.value],
          page: currentPage.value,
          limit: rowsPerPage.value,
        );
        final rawJob = _map(data['bomJob'] ?? data['job'] ?? data['bom']);
        final foundLeadId = (projectId.value.isNotEmpty
                ? projectId.value
                : (rawJob['leadId'] ??
                    data['leadId'] ??
                    rawJob['projectId'] ??
                    data['projectId'] ??
                    rawJob['lead']?['_id'] ??
                    data['lead']?['_id'] ??
                    ''))
            .toString();
        if (foundLeadId.isNotEmpty) {
          projectId.value = foundLeadId;
        }

        Map<String, dynamic> projectDetail = {};
        if (foundLeadId.isNotEmpty) {
          projectDetail = await repository.fetchProjectDetail(foundLeadId);
        }

        _applyJob(data, id, projectDetail: projectDetail);
      } else if (projectId.value.isNotEmpty) {
        final data = await repository.fetch(projectId.value);
        _applyConsolidatedData(data, projectId.value);
      } else {
        throw Exception('BOM job id is missing.');
      }
    } catch (error) {
      errorMessage.value = error.toString().replaceFirst('Exception: ', '');
      if (summary.value == null) {
        _clear();
      }
    } finally {
      isLoading.value = false;
    }
  }

  void _applyConsolidatedData(Map<String, dynamic> data, String leadId) {
    final document = BomDocumentMapper.fromApi(
      projectId: leadId,
      response: data,
    );
    projectName.value = Get.parameters['name'] ?? document.projectName;
    projectId.value = document.projectId;
    bomId.value = document.bomId;
    buildingName.value = '';
    customerName.value = Get.parameters['customer'] ?? document.customerName;
    jobId.value = Get.parameters['projectJobId'] ?? document.jobId;
    date.value = document.date;
    sourceFileUrl.value = document.sourceFileUrl;
    summary.value = document.summary;
    missingSummary.value = document.missingSummary;
    bomItems.assignAll(document.items);
    final groups = <String, List<BomItemModel>>{};
    for (final item in document.items) {
      groups.putIfAbsent(item.category, () => []).add(item);
    }
    groupedBomItems.assignAll(groups);

    pricedItems.value = document.items.where((i) => i.amount.isNotEmpty && i.amount != '\$0.00').length;
    qtyTotal.value = document.items.fold(0, (sum, item) => sum + item.qty);
    totalWeightLbs.value = _number(document.summary.totalWeight);
    totalTons.value = totalWeightLbs.value / 2000;
  }

  Future<void> changeRowsPerPage(int rows) async {
    if (rows == rowsPerPage.value) return;
    rowsPerPage.value = rows;
    currentPage.value = 1;
    await loadBomData();
  }

  void _applyJob(
    Map<String, dynamic> data,
    String bomJobId, {
    Map<String, dynamic> projectDetail = const {},
  }) {
    final rawSummary = _map(data['summary'] ?? data['summaryData']);
    final rawJob = _map(data['bomJob'] ?? data['job'] ?? data['bom']);
    final rawLead =
        _map(projectDetail['lead'] ?? rawJob['lead'] ?? data['lead']);
    final rawClient = _map(projectDetail['client'] ??
        rawLead['customer'] ??
        rawJob['client'] ??
        data['client'] ??
        data['customer']);
    final rawProject = _map(rawJob['project'] ??
        data['project'] ??
        rawJob['projectSnapshot'] ??
        data['projectSnapshot']);

    buildingId.value = _nestedId(rawJob['buildingId'] ?? data['buildingId']);
    isConfirmed.value =
        rawJob['isConfirmed'] == true || data['isConfirmed'] == true;

    final rawGroups = _map(
      data['itemsByCategory'] ?? data['groupedItems'] ?? data['categories'],
    );
    final rawItemsList =
        data['items'] ?? data['lineItems'] ?? data['bomItems'] ?? rawJob['items'];

    final groups = <String, List<BomItemModel>>{};

    if (rawGroups.isNotEmpty) {
      for (final entry in rawGroups.entries) {
        final categoryName = entry.key;
        final val = entry.value;
        if (val is List) {
          final items = val
              .whereType<Map>()
              .map(
                (raw) =>
                    _jobItem(Map<String, dynamic>.from(raw), categoryName),
              )
              .toList();
          if (items.isNotEmpty) groups[categoryName] = items;
        }
      }
    } else if (rawItemsList is List) {
      for (final raw in rawItemsList.whereType<Map>()) {
        final itemMap = Map<String, dynamic>.from(raw);
        final categoryName =
            (itemMap['category'] ??
                    itemMap['group'] ??
                    itemMap['section'] ??
                    'ANGLES')
                .toString();
        final model = _jobItem(itemMap, categoryName);
        groups.putIfAbsent(categoryName, () => []).add(model);
      }
    }

    groupedBomItems.assignAll(groups);
    bomItems.assignAll(groups.values.expand((items) => items));

    totalEntries.value = _int(
      data['total'] ?? rawSummary['totalItems'] ?? bomItems.length,
    );

    // Project Name
    final nameParam = Get.parameters['name']?.trim();
    final pName = (nameParam != null && nameParam.isNotEmpty)
        ? nameParam
        : (projectDetail['projectName'] ??
                rawLead['projectName'] ??
                rawJob['projectName'] ??
                data['projectName'] ??
                'BRANDON CUTTS')
            .toString();
    projectName.value = pName;

    bomId.value = bomJobId;

    // Building Name
    final paramBuilding = Get.parameters['buildingName']?.trim();
    String? foundBuildingName;
    final bId = buildingId.value;
    final buildingsList = projectDetail['buildings'] ?? data['buildings'];
    if (buildingsList is List && buildingsList.isNotEmpty) {
      for (final b in buildingsList) {
        if (b is Map) {
          final bNum = b['buildingNumber'];
          final idMatch = bId.isNotEmpty &&
              (b['_id']?.toString() == bId ||
                  b['id']?.toString() == bId ||
                  b['buildingId']?.toString() == bId);
          if (idMatch) {
            foundBuildingName = (b['name'] ??
                    b['buildingName'] ??
                    (bNum != null ? 'Building -$bNum' : null))
                ?.toString();
            break;
          }
          if (foundBuildingName == null && bNum != null) {
            foundBuildingName = 'Building -$bNum';
          }
        }
      }
    }
    final bNum = rawJob['buildingNumber'] ?? data['buildingNumber'];
    final computedBuilding =
        (bNum != null && '$bNum'.trim().isNotEmpty && '$bNum' != 'N/A')
            ? 'Building -$bNum'
            : null;

    if (paramBuilding != null &&
        paramBuilding.isNotEmpty &&
        !paramBuilding.endsWith('N/A')) {
      buildingName.value = paramBuilding;
    } else if (foundBuildingName != null && foundBuildingName.isNotEmpty) {
      buildingName.value = foundBuildingName;
    } else if (computedBuilding != null) {
      buildingName.value = computedBuilding;
    } else if (buildingName.value.isEmpty || buildingName.value.endsWith('N/A')) {
      buildingName.value = 'Building -2';
    }

    // Customer Name
    final custParam = Get.parameters['customer']?.trim();
    final candidateCustomer = (rawClient['name'] ??
            rawClient['firstName'] ??
            projectDetail['clientName'] ??
            rawLead['clientName'] ??
            rawLead['customerName'] ??
            rawProject['customerName'] ??
            rawProject['clientName'] ??
            rawJob['customerName'] ??
            data['customerName'])
        ?.toString()
        .trim();

    if (custParam != null && custParam.isNotEmpty && custParam != 'N/A') {
      customerName.value = custParam;
    } else if (candidateCustomer != null &&
        candidateCustomer.isNotEmpty &&
        candidateCustomer != 'N/A') {
      customerName.value = candidateCustomer;
    } else {
      customerName.value = 'Pinki';
    }

    // Job Id
    final jobParam = Get.parameters['projectJobId']?.trim();
    final candidateJobId = (projectDetail['jobId'] ??
            rawLead['jobId'] ??
            rawLead['job_id'] ??
            rawProject['jobId'] ??
            rawJob['jobId'] ??
            data['jobId'])
        ?.toString()
        .trim();

    if (jobParam != null && jobParam.isNotEmpty && jobParam != 'N/A') {
      jobId.value = jobParam;
    } else if (candidateJobId != null &&
        candidateJobId.isNotEmpty &&
        candidateJobId != 'N/A') {
      jobId.value = candidateJobId;
    } else {
      jobId.value = '2026017';
    }

    // Date
    final dateParam = Get.parameters['date']?.trim();
    final candidateDate = projectDetail['createdAt'] ??
        projectDetail['createdOn'] ??
        rawLead['createdAt'] ??
        rawJob['createdAt'] ??
        data['createdAt'] ??
        rawJob['updatedAt'] ??
        data['updatedAt'];

    if (dateParam != null &&
        dateParam.isNotEmpty &&
        dateParam != '-' &&
        dateParam != 'N/A') {
      date.value = _formatDate(dateParam);
    } else if (candidateDate != null) {
      date.value = _formatDate(candidateDate);
    } else {
      date.value = '03/10/2026';
    }

    sourceFileUrl.value =
        (rawJob['fileUrl'] ?? data['fileUrl'] ?? '').toString();

    final totalItems = _int(rawSummary['totalItems'] ?? bomItems.length);
    pricedItems.value = _int(
      rawSummary['pricedItems'] ??
          bomItems.where((i) => !i.isMissing).length,
    );
    final unpriced = _int(
      rawSummary['unpricedItems'] ??
          bomItems.where((i) => i.isMissing).length,
    );
    final weight = _double(
      rawSummary['totalWeight'] ??
          bomItems.fold(0.0, (s, i) => s + _double(i.weight)),
    );
    final cost = _double(
      rawSummary['totalCost'] ??
          bomItems.fold(0.0, (s, i) => s + _double(i.amount)),
    );

    if (rawSummary.isNotEmpty || summary.value == null) {
      summary.value = BomSummaryModel(
        totalItems: totalItems,
        totalWeight: '${_compact(weight)} lbs',
        totalPanelsArea: '0 sq ft',
        totalCost: '\$${cost.toStringAsFixed(2)}',
      );
      missingSummary.value = MissingItemCostSummaryModel(
        totalAmount: 0,
        missingItemQty: unpriced,
      );
    }
  }

  Future<void> confirmBom() async {
    if (buildingId.value.isEmpty || isConfirming.value) return;
    isConfirming.value = true;
    try {
      await repository.confirmBuilding(buildingId.value);
      isConfirmed.value = true;
      final pId = projectId.value.isNotEmpty
          ? projectId.value
          : (Get.parameters['projectId'] ?? Get.parameters['id'] ?? '');
      if (pId.isNotEmpty) {
        await repository.updateProjectLifecycle(pId, 'bom_review');
      }
      if (Get.isRegistered<ProjectDetailsController>()) {
        final projectController = Get.find<ProjectDetailsController>();
        projectController.markBuildingAsConfirmed(buildingId.value);
        projectController.loadProjectDetails();
      }
      Get.back();
      Future.microtask(() {
        if (Get.isRegistered<ProjectDetailsController>()) {
          Get.dialog(const UploadBomDialog());
        }
      });
    } catch (error) {
      CommonSnackbar.showError(
        title: 'Confirmation failed',
        message: error.toString(),
      );
    } finally {
      isConfirming.value = false;
    }
  }

  BomItemModel _jobItem(Map<String, dynamic> item, String category) {
    final rawCost =
        item['finalTotalCost'] ??
        item['totalCost'] ??
        item['amount'] ??
        item['totalPrice'] ??
        item['price'] ??
        item['cost'];

    final isPriced =
        item['isPriced'] == true ||
        (rawCost != null &&
            '$rawCost'.trim().isNotEmpty &&
            '$rawCost' != '0' &&
            '$rawCost' != '0.0');

    final qtyVal = _int(
      item['qty'] ??
          item['quantity'] ??
          item['count'] ??
          item['totalQty'] ??
          item['noOfItems'] ??
          item['pieces'],
    );

    final markVal =
        (item['mark'] ??
                item['markId'] ??
                item['markNumber'] ??
                item['markNo'] ??
                item['mark_no'] ??
                item['itemCode'] ??
                item['tag'] ??
                '-')
            .toString()
            .trim();

    final descVal =
        (item['description'] ??
                item['desc'] ??
                item['name'] ??
                item['title'] ??
                '-')
            .toString()
            .trim();

    final partVal =
        (item['partCode'] ??
                item['part'] ??
                item['partNumber'] ??
                item['part_number'] ??
                item['partName'] ??
                '-')
            .toString()
            .trim();

    final colorVal =
        (item['color'] ?? item['partColor'] ?? item['colour'] ?? '-')
            .toString()
            .trim();

    final thickVal =
        (item['thick'] ??
                item['thickness'] ??
                item['gauge'] ??
                item['type'] ??
                '--')
            .toString()
            .trim();

    final lengthVal =
        (item['lengthRaw'] ??
                item['length'] ??
                item['itemLength'] ??
                item['len'] ??
                (item['lengthFeet'] == null
                    ? '--'
                    : "${item['lengthFeet']}'"))
            .toString()
            .trim();

    final weightVal = _compact(
      _double(item['weight'] ?? item['totalWeight'] ?? item['itemWeight']),
    );

    final amountStr = isPriced
        ? (rawCost != null && num.tryParse('$rawCost') != null
            ? '\$${_double(rawCost).toStringAsFixed(2)}'
            : '$rawCost')
        : 'Unpriced';

    final categoryVal =
        (item['category'] ?? item['group'] ?? item['section'] ?? category)
            .toString()
            .trim();

    return BomItemModel(
      category: categoryVal.isNotEmpty ? categoryVal : category,
      qty: qtyVal,
      mark: markVal.isNotEmpty ? markVal : '-',
      description: descVal.isNotEmpty ? descVal : '-',
      part: partVal.isNotEmpty ? partVal : '-',
      color: colorVal.isNotEmpty ? colorVal : '-',
      angle: '-',
      thick: thickVal.isNotEmpty ? thickVal : '--',
      length: lengthVal.isNotEmpty ? lengthVal : '--',
      weight: weightVal,
      amount: amountStr,
      isMissing: !isPriced,
      isFrame:
          filters[selectedTabIndex.value] == 'frames' ||
          categoryVal.toLowerCase().contains('frame') ||
          item['isFrame'] == true,
      isMatched:
          filters[selectedTabIndex.value] == 'matched' ||
          item['isMatched'] == true,
    );
  }

  void _clear() {
    projectName.value = '';
    bomId.value = '';
    date.value = '';
    jobId.value = '';
    customerName.value = '';
    totalCost.value = '';
    sourceFileUrl.value = '';
    summary.value = null;
    missingSummary.value = null;
    bomItems.clear();
    groupedBomItems.clear();
    qtyTotal.value = 0;
    totalWeightLbs.value = 0;
    totalTons.value = 0;
    totalCostAmount.value = 0;
  }

  void selectTab(int index) {
    selectedTabIndex.value = index;
    currentPage.value = 1;
    loadBomData();
  }

  void changePage(int page) {
    currentPage.value = page;
    loadBomData();
  }

  Future<void> downloadExcel() async {
    try {
      if (sourceFileUrl.value.isNotEmpty) {
        try {
          final response = await Dio().get<List<int>>(
            sourceFileUrl.value,
            options: Options(responseType: ResponseType.bytes),
          );
          if (response.data != null && response.data!.isNotEmpty) {
            final savedPath = await FileExportService.saveFileBytes(
              fileName: '${bomId.value.isEmpty ? 'bom' : bomId.value}_details',
              extension: 'xlsx',
              bytes: Uint8List.fromList(response.data!),
              mimeType: MimeType.microsoftExcel,
              mimeTypeString:
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            );
            CommonSnackbar.showSuccess(
              title: 'Download complete',
              message: 'Saved: $savedPath',
            );
            return;
          }
        } catch (_) {}
      }

      if (bomItems.isNotEmpty) {
        final rows = <List<dynamic>>[
          const [
            'Category',
            'Part Code',
            'Description',
            'Color',
            'Mark',
            'QTY',
            'Length',
            'Weight',
            'Total Cost',
          ],
          ...bomItems.map(
            (item) => [
              item.category,
              item.part,
              item.description,
              item.color,
              item.mark,
              item.qty,
              item.length,
              item.weight,
              item.amount,
            ],
          ),
        ];
        final savedPath = await FileExportService.saveExcel(
          fileName: '${bomId.value.isEmpty ? 'bom' : bomId.value}_details',
          rows: rows,
        );
        CommonSnackbar.showSuccess(
          title: 'Download complete',
          message: 'Saved: $savedPath',
        );
      } else {
        throw Exception('BOM data is not available to download.');
      }
    } catch (error) {
      CommonSnackbar.showError(
        title: 'Download failed',
        message: error.toString(),
      );
    }
  }

  void shareWithShippers() {
    final pId = projectId.value.isNotEmpty
        ? projectId.value
        : (Get.parameters['projectId'] ?? Get.parameters['id'] ?? '');
    if (pId.isEmpty) {
      CommonSnackbar.showError(
        title: 'Share unavailable',
        message: 'Project ID is missing for this BOM.',
      );
      return;
    }
    Get.toNamed(
      AppRoutes.generateShipperOrder,
      parameters: {
        'id': pId,
        'name': projectName.value.isNotEmpty
            ? projectName.value
            : (Get.parameters['name'] ?? 'Project'),
      },
    );
  }

  double _number(String value) =>
      double.tryParse(value.replaceAll(RegExp(r'[^0-9.-]'), '')) ?? 0;

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : {};
  int _int(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  double _double(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
  String _compact(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);
  String _nestedId(dynamic value) => value is Map
      ? (value['_id'] ?? value['id'] ?? '').toString()
      : (value ?? '').toString();

  String _formatDate(dynamic value) {
    if (value == null || '$value'.trim().isEmpty || '$value' == 'null') {
      return '-';
    }
    final str = '$value'.trim();
    if (RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(str)) return str;
    final date = DateTime.tryParse(str)?.toLocal();
    if (date == null) return str;
    return '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}';
  }
}
