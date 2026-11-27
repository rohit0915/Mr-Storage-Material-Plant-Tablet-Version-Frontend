import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:async';
import 'dart:typed_data';
import '../../../app/services/file_export_service.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../model/project_details_model.dart';
import '../repository/project_details_repository.dart';

class ProjectDetailsController extends GetxController {
  final ProjectDetailsRepository? repository;

  ProjectDetailsController({this.repository});

  final RxBool isLoading = true.obs;
  final RxBool isUpdatingLifecycle = false.obs;
  final RxBool isAddingNote = false.obs;
  final RxString errorMessage = ''.obs;

  final RxInt currentStepIndex = 1.obs; // Step 2 (0-indexed 1)

  // Reactive Header & Summary Card Attributes
  final RxString projectName = ''.obs;
  final RxString jobId = ''.obs;
  final RxString poNumber = ''.obs;
  final RxString projectSubtitle = ''.obs;
  final RxString projectStatus = ''.obs;
  final RxString buildingType = ''.obs;
  final RxString numberOfBuildings = '1'.obs;
  final RxString quoteValue = ''.obs;
  final RxString createdOn = ''.obs;
  final RxString location = ''.obs;

  // Contact Information
  final RxString customerName = ''.obs;
  final RxString customerPhone = ''.obs;
  final RxString customerEmail = ''.obs;
  final RxString customerAddress = ''.obs;

  // Assignment & Contract Info
  final RxString salesPerson = ''.obs;
  final RxString signedContractDate = ''.obs;

  // Active Step Details
  final RxString activeStepTitle = ''.obs;
  final RxString activeStepDesc = ''.obs;
  final RxString plannedStartDate = ''.obs;
  final RxString targetCompletionDate = ''.obs;
  final RxString assignedPlanner = ''.obs;
  final RxString activeStepPriority = 'Medium'.obs;
  final RxString nextStepTitle = ''.obs;

  // Lists
  final RxList<LifecycleStepModel> lifecycleSteps = <LifecycleStepModel>[].obs;
  final RxList<InvoiceItemModel> invoices = <InvoiceItemModel>[].obs;
  final RxList<ActivityTimelineItemModel> activities =
      <ActivityTimelineItemModel>[].obs;
  final RxList<String> notes = <String>[].obs;

  final RxString selectedUploadedFile = ''.obs;
  final RxString uploadedFileSize = ''.obs;
  final RxList<PlatformFile> selectedUploadFiles = <PlatformFile>[].obs;
  final RxList<Map<String, dynamic>> buildings = <Map<String, dynamic>>[].obs;
  final RxMap<String, Map<String, dynamic>> existingDrawings =
      <String, Map<String, dynamic>>{}.obs;
  final RxMap<String, Map<String, dynamic>> existingBomFiles =
      <String, Map<String, dynamic>>{}.obs;
  final RxString selectedBuildingId = ''.obs;
  final RxBool isUploading = false.obs;
  final RxDouble uploadProgress = 0.0.obs;
  final RxString uploadError = ''.obs;
  final RxBool isPollingBom = false.obs;
  Timer? _bomStatusTimer;
  final Set<String> _pendingBomJobIds = <String>{};

  String projectId = '';

  @override
  void onInit() {
    super.onInit();
    if (Get.parameters.containsKey('id') && Get.parameters['id'] != null) {
      projectId = Get.parameters['id']!;
    } else if (Get.arguments != null && Get.arguments is String) {
      projectId = Get.arguments as String;
    }
    loadProjectDetails();
  }

  @override
  void onClose() {
    _bomStatusTimer?.cancel();
    super.onClose();
  }

  Future<void> loadProjectDetails() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      if (repository == null || projectId.isEmpty) {
        errorMessage.value = 'Project id is missing.';
        _loadDefaultData();
        return;
      }

      // The detail request is the source of truth for the page. Do not discard a
      // valid detail response when an optional section endpoint fails.
      final detailData = await repository!.fetchProjectDetail(projectId);
      if (detailData == null) {
        errorMessage.value = 'Project details were not found.';
        _loadDefaultData();
        return;
      }

      final leadObj = _asStringMap(detailData['lead']);
      final clientObj = _asStringMap(
        detailData['client'] ??
            detailData['customer'] ??
            leadObj['customerId'] ??
            leadObj['customer'],
      );

      final pName =
          (detailData['projectName'] ?? leadObj['projectName'] ?? 'Project')
              .toString();
      final jId =
          (detailData['jobId'] ??
                  leadObj['jobId'] ??
                  detailData['projectId'] ??
                  detailData['_id'] ??
                  '')
              .toString();

      final poObj = detailData['poOrder'] ?? leadObj['poOrder'];
      final poNum =
          (detailData['poNumber'] ??
                  (poObj is Map ? poObj['poNumber'] : null) ??
                  leadObj['poNumber'] ??
                  '')
              .toString();

      final cFirst = (clientObj['firstName'] ?? '').toString();
      final cLast = (clientObj['lastName'] ?? '').toString();
      final cNameRaw =
          (clientObj['name'] ??
                  detailData['clientName'] ??
                  (cFirst.isNotEmpty ? '$cFirst $cLast'.trim() : 'Customer'))
              .toString();

      projectName.value = pName;
      jobId.value = jId;
      poNumber.value = poNum;
      projectSubtitle.value = jId.isNotEmpty ? '$jId | $cNameRaw' : cNameRaw;

      final rawStatus =
          (detailData['lifecycleStatus'] ??
                  detailData['drawingStatus'] ??
                  detailData['status'] ??
                  leadObj['lifecycleStatus'] ??
                  'pending')
              .toString();
      projectStatus.value = _formatStatusText(rawStatus);

      buildingType.value =
          (detailData['buildingType'] ??
                  leadObj['buildingType'] ??
                  detailData['type'] ??
                  'N/A')
              .toString();
      numberOfBuildings.value =
          (detailData['numberOfBuildings'] ??
                  leadObj['numberOfBuildings'] ??
                  detailData['buildings']?.length ??
                  1)
              .toString();

      final qVal = detailData['quoteValue'] ?? leadObj['quoteValue'];
      quoteValue.value = _formatCurrency(qVal);

      createdOn.value = _formatDate(
        (detailData['createdAt'] ??
                detailData['createdOn'] ??
                leadObj['createdAt'])
            ?.toString(),
      );
      location.value =
          (detailData['location'] ??
                  leadObj['location'] ??
                  detailData['address'] ??
                  'N/A')
              .toString();

      // Contact Information
      customerName.value = cNameRaw;
      customerPhone.value = _parsePhone(clientObj['phone'] ?? leadObj['phone']);
      customerEmail.value = (clientObj['email'] ?? leadObj['email'] ?? 'N/A')
          .toString();
      customerAddress.value = (clientObj['address'] ?? location.value)
          .toString();

      // Assignment & Contract Info
      salesPerson.value = _parseSalesPerson(detailData, leadObj);

      final agreement = _asStringMap(detailData['agreement']);
      final signedRaw =
          (agreement['createdAt'] ??
                  detailData['signedContractDate'] ??
                  detailData['contractDate'])
              ?.toString();
      signedContractDate.value =
          (signedRaw != null && signedRaw != 'null' && signedRaw.isNotEmpty)
          ? _formatDate(signedRaw)
          : 'N/A';

      final actList = detailData['activityLog'] ?? leadObj['activityLog'];
      if (actList is List && actList.isNotEmpty) {
        final mappedActivities = actList.map((a) {
          final rawMsg =
              (a['displayMessage'] ?? a['message'] ?? a['title'] ?? '')
                  .toString();
          final rawAction = (a['action'] ?? '').toString();
          final titleStr = rawMsg.isNotEmpty
              ? rawMsg
              : _formatActionName(rawAction);

          String performer = '';
          if (a['performedBy'] != null) {
            if (a['performedBy'] is Map) {
              performer =
                  (a['performedBy']['name'] ?? a['performedBy']['email'] ?? '')
                      .toString();
            } else if (a['performedBy'] is String) {
              performer = a['performedBy'].toString();
            }
          }

          final subtitleStr = performer.isNotEmpty
              ? 'by $performer'
              : _formatActionName(rawAction);

          return ActivityTimelineItemModel(
            title: titleStr,
            subtitle: subtitleStr,
            date: _formatDate(
              a['createdAt']?.toString() ?? a['date']?.toString(),
            ),
          );
        }).toList();
        activities.assignAll(mappedActivities);
      } else {
        _loadDefaultActivities();
      }

      final optionalResults = await Future.wait<dynamic>([
        _withoutFailure(repository!.fetchLifecycle(projectId)),
        _withoutFailure(repository!.fetchInvoices(projectId)),
        _withoutFailure(repository!.fetchNotes(projectId)),
        _withoutFailure(repository!.fetchBuildings(projectId)),
        _withoutFailure(repository!.fetchExistingDrawings(projectId)),
      ]);
      final lifecycleData = optionalResults[0] as Map<String, dynamic>?;
      final invoicesData = optionalResults[1] as List<dynamic>?;
      final notesData = optionalResults[2] as List<dynamic>?;
      final buildingData = optionalResults[3] as List<Map<String, dynamic>>?;
      buildings.assignAll(buildingData ?? const []);
      _mapExistingFiles(
        optionalResults[4] as Map<String, dynamic>?,
        target: existingDrawings,
        keys: const ['drawings', 'files', 'versions'],
      );
      _syncBomFilesFromBuildings(buildingData ?? const []);
      if (buildings.isNotEmpty && selectedBuildingId.value.isEmpty) {
        selectedBuildingId.value = buildingId(buildings.first);
      }

      final historyList =
          detailData['lifecycleHistory'] ??
          leadObj['lifecycleHistory'] ??
          lifecycleData?['steps'] ??
          lifecycleData?['history'];

      final statusFromLifecycle = (lifecycleData?['lifecycleStatus'] ??
              lifecycleData?['currentStage'] ??
              lifecycleData?['stage'] ??
              lifecycleData?['status'])
          ?.toString();

      final effectiveStatus = (statusFromLifecycle != null &&
              statusFromLifecycle.trim().isNotEmpty)
          ? statusFromLifecycle.trim()
          : rawStatus;

      projectStatus.value = _formatStatusText(effectiveStatus);

      _buildLifecycleStepsFromHistory(
        effectiveStatus,
        historyList is List ? historyList : null,
      );

      // 3. Map Invoices
      if (invoicesData != null && invoicesData.isNotEmpty) {
        final mappedInvoices = invoicesData.whereType<Map>().map((inv) {
          return InvoiceItemModel(
            invoiceNumber: (inv['number'] ?? inv['invoiceNumber'] ?? '—')
                .toString(),
            dueDate: _formatDate(
              (inv['dueDate'] ?? inv['createdAt'])?.toString(),
            ),
            amount: _formatCurrency(inv['amount']),
            paid: _formatCurrency(inv['paid'] ?? inv['amountPaid']),
            amountDue: _formatCurrency(inv['dueAmount'] ?? inv['amountDue']),
            isPaid: (inv['status'] ?? '').toString().toLowerCase() == 'paid',
          );
        }).toList();
        invoices.assignAll(mappedInvoices);
      } else {
        invoices.clear();
      }

      // 4. Map Notes
      final leadNotes = detailData['leadNotes'] ?? notesData;
      if (leadNotes is List && leadNotes.isNotEmpty) {
        final mappedNotes = leadNotes.map((n) {
          if (n is String) return n;
          if (n is Map && n['note'] != null) return n['note'].toString();
          if (n is Map && n['text'] != null) return n['text'].toString();
          return n.toString();
        }).toList();
        notes.assignAll(mappedNotes);
      } else {
        notes.clear();
      }
    } catch (e) {
      errorMessage.value = e.toString();
      _loadDefaultData();
    } finally {
      isLoading.value = false;
    }
  }

  List<List<dynamic>> get _invoiceRows => [
    const [
      'Invoice Number',
      'Due Date',
      'Amount',
      'Paid',
      'Amount Due',
      'Status',
    ],
    ...invoices.map(
      (item) => [
        item.invoiceNumber,
        item.dueDate,
        item.amount,
        item.paid,
        item.amountDue,
        item.isPaid ? 'Paid' : 'Pending',
      ],
    ),
  ];

  Future<Uint8List> _invoicePdf() => FileExportService.tablePdf(
    title: 'Invoice List',
    subtitle: projectName.value,
    headers: _invoiceRows.first.cast<String>(),
    rows: _invoiceRows.skip(1).toList(),
  );

  Future<void> downloadInvoicesPdf() async {
    try {
      final bytes = await _invoicePdf();
      final savedPath = await FileExportService.savePdf(
        fileName: 'invoices_${projectId.isEmpty ? 'project' : projectId}',
        bytes: bytes,
      );
      CommonSnackbar.showSuccess(
        title: 'Download complete',
        message: 'Saved: $savedPath',
      );
    } catch (error) {
      CommonSnackbar.showError(
        title: 'Download failed',
        message: error.toString(),
      );
    }
  }

  Future<void> downloadInvoicesExcel() async {
    try {
      final savedPath = await FileExportService.saveExcel(
        fileName: 'invoices_${projectId.isEmpty ? 'project' : projectId}',
        rows: _invoiceRows,
      );
      CommonSnackbar.showSuccess(
        title: 'Download complete',
        message: 'Saved: $savedPath',
      );
    } catch (error) {
      CommonSnackbar.showError(
        title: 'Download failed',
        message: error.toString(),
      );
    }
  }

  Future<void> printInvoices() async {
    try {
      await FileExportService.printPdf(
        name: 'Invoice List',
        bytes: await _invoicePdf(),
      );
    } catch (error) {
      CommonSnackbar.showError(
        title: 'Print failed',
        message: error.toString(),
      );
    }
  }

  Future<void> pickUploadFiles({required bool isBom}) async {
    uploadError.value = '';
    final result = await FilePicker.pickFiles(
      allowedExtensions: isBom
          ? const ['txt', 'out']
          : const ['pdf', 'jpg', 'jpeg', 'png', 'svg', 'zip'],
      type: FileType.custom,
    );
    if (result.isEmpty) return;
    if (result.length > 5) {
      uploadError.value = 'You can upload a maximum of 5 files.';
      return;
    }
    selectedUploadFiles.assignAll(result);
  }

  void removeUploadFile(int index) {
    if (index >= 0 && index < selectedUploadFiles.length) {
      selectedUploadFiles.removeAt(index);
    }
  }

  void resetUpload() {
    selectedUploadFiles.clear();
    uploadError.value = '';
    uploadProgress.value = 0;
  }

  void selectBuildingForUpload(String buildingId) {
    selectedBuildingId.value = buildingId;
    selectedUploadFiles.clear();
    uploadError.value = '';
  }

  Map<String, dynamic>? existingFileForBuilding(
    String buildingId, {
    required bool isBom,
  }) => isBom ? existingBomFiles[buildingId] : existingDrawings[buildingId];

  String buildingId(Map<String, dynamic> building) =>
      _nestedId(building['buildingId'] ?? building['_id'] ?? building['id']);

  String buildingName(Map<String, dynamic> building) =>
      (building['name'] ??
              building['buildingName'] ??
              (building['buildingNumber'] != null
                  ? 'Building ${building['buildingNumber']}'
                  : 'Building'))
          .toString();

  Future<bool> uploadSelectedFiles({required bool isBom}) async {
    if (repository == null || projectId.isEmpty) {
      uploadError.value = 'Project id is missing.';
      return false;
    }
    if (selectedBuildingId.value.isEmpty) {
      uploadError.value = 'Please select a building.';
      return false;
    }
    if (selectedUploadFiles.isEmpty) {
      uploadError.value = 'Please select at least one file.';
      return false;
    }

    isUploading.value = true;
    uploadError.value = '';
    uploadProgress.value = 0;
    try {
      final registeredFiles = <Map<String, dynamic>>[];
      for (var i = 0; i < selectedUploadFiles.length; i++) {
        final file = selectedUploadFiles[i];
        final extension = _extension(file.name);
        final contentType = _contentType(extension);
        final presigned = await repository!.createPresignedUpload(
          fileName: file.name,
          fileType: contentType,
          folder: isBom ? 'boms' : 'drawings',
        );
        final uploadUrl = (presigned['uploadUrl'] ?? '').toString();
        final fileUrl = (presigned['fileUrl'] ?? '').toString();
        if (uploadUrl.isEmpty || fileUrl.isEmpty) {
          throw Exception('Upload URL was not returned for ${file.name}.');
        }
        await repository!.uploadToPresignedUrl(
          uploadUrl: uploadUrl,
          bytes: await file.readAsBytes(),
          contentType: contentType,
          onProgress: (sent, total) {
            final fileProgress = total > 0 ? sent / total : 0.0;
            uploadProgress.value =
                (i + fileProgress) / selectedUploadFiles.length;
          },
        );
        registeredFiles.add({
          'buildingId': selectedBuildingId.value,
          'fileUrl': fileUrl,
          'fileName': file.name,
          if (isBom) 'fileFormat': _bomFormat(extension),
        });
      }

      if (isBom) {
        final jobs = await repository!.registerBomFiles(
          leadId: projectId,
          bomFiles: registeredFiles,
        );
        _pendingBomJobIds.addAll(
          jobs
              .map((job) => (job['bomJobId'] ?? job['jobId'] ?? '').toString())
              .where((id) => id.isNotEmpty),
        );
        if (currentStepIndex.value < 2) {
          // Advance to 'bom_received' (Step 3)
          await safeUpdateLifecycle('bom_received');
        }
      } else {
        await repository!.registerDrawings(
          leadId: projectId,
          drawings: registeredFiles,
        );
        if (currentStepIndex.value < 1) {
          // Advance to 'drawings_received' (Step 2)
          await safeUpdateLifecycle('drawings_received');
        }
      }
      await _reloadExistingUploads();
      if (isBom) _startBomStatusPolling();
      uploadProgress.value = 1;
      selectedUploadFiles.clear();
      return true;
    } catch (error) {
      uploadError.value = error.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isUploading.value = false;
    }
  }

  final RxBool isConsolidatingBom = false.obs;

  bool get canConsolidateBom {
    if (buildings.isEmpty) return false;
    return buildings.every((building) {
      final file = existingBomFiles[buildingId(building)];
      return file != null && file['isConfirmed'] == true;
    });
  }

  Future<bool> generateConsolidatedBom() async {
    if (repository == null || projectId.isEmpty || isConsolidatingBom.value) {
      return false;
    }
    if (!canConsolidateBom) {
      uploadError.value =
          'All building BOM files must finish extraction and be confirmed before consolidation.';
      return false;
    }
    isConsolidatingBom.value = true;
    uploadError.value = '';
    try {
      await repository!.generateConsolidatedBom(projectId);
      if (currentStepIndex.value < 3) {
        // Advance to 'bom_review' (Step 4)
        await safeUpdateLifecycle('bom_review');
      }
      return true;
    } catch (error) {
      uploadError.value = error.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isConsolidatingBom.value = false;
    }
  }

  String _contentType(String? extension) {
    switch ((extension ?? '').toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'svg':
        return 'image/svg+xml';
      case 'zip':
        return 'application/zip';
      case 'csv':
        return 'text/csv';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'xls':
        return 'application/vnd.ms-excel';
      case 'out':
        return 'text/plain';
      default:
        return 'application/octet-stream';
    }
  }

  String _bomFormat(String? extension) =>
      (extension ?? 'unknown').toLowerCase();

  String _extension(String fileName) {
    final dot = fileName.lastIndexOf('.');
    return dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
  }

  String _nestedId(dynamic value) {
    if (value is Map) {
      return (value['_id'] ?? value['id'] ?? '').toString();
    }
    return (value ?? '').toString();
  }

  Future<void> _reloadExistingUploads() async {
    if (repository == null || projectId.isEmpty) return;
    final results = await Future.wait([
      _withoutFailure(repository!.fetchExistingDrawings(projectId)),
      _withoutFailure(repository!.fetchBuildings(projectId)),
    ]);
    _mapExistingFiles(
      results[0] as Map<String, dynamic>?,
      target: existingDrawings,
      keys: const ['drawings', 'files', 'versions'],
    );
    final refreshedBuildings = results[1] as List<Map<String, dynamic>>?;
    if (refreshedBuildings != null) {
      buildings.assignAll(refreshedBuildings);
      _syncBomFilesFromBuildings(refreshedBuildings);
    }
  }

  void markBuildingAsConfirmed(String bId) {
    if (bId.isEmpty) return;
    final existing = existingBomFiles[bId];
    if (existing != null) {
      existingBomFiles[bId] = {
        ...existing,
        'isConfirmed': true,
        'isBomConfirmed': true,
        'status': 'BOM Confirmed',
        'bomJobStatus': 'confirmed',
      };
    }
    for (var i = 0; i < buildings.length; i++) {
      final id = buildingId(buildings[i]);
      if (id == bId) {
        buildings[i] = {
          ...buildings[i],
          'isConfirmed': true,
          'isBomConfirmed': true,
          'status': 'BOM Confirmed',
          'bomJobStatus': 'confirmed',
        };
        break;
      }
    }
    existingBomFiles.refresh();
    buildings.refresh();
  }

  void _syncBomFilesFromBuildings(List<Map<String, dynamic>> source) {
    _mapExistingFiles(
      <String, dynamic>{'buildings': source},
      target: existingBomFiles,
      keys: const ['latestBomJob'],
    );
    for (final building in source) {
      final latest = building['latestBomJob'];
      if (latest is! Map) continue;
      final status = (latest['status'] ?? building['bomJobStatus'] ?? '')
          .toString()
          .toLowerCase();
      final jobId = (latest['bomJobId'] ?? latest['jobId'] ?? '').toString();
      if (jobId.isNotEmpty && (status == 'queued' || status == 'processing')) {
        _pendingBomJobIds.add(jobId);
      }
    }
    if (_pendingBomJobIds.isNotEmpty) _startBomStatusPolling();
  }

  void _startBomStatusPolling() {
    if (_pendingBomJobIds.isEmpty || repository == null) return;
    _bomStatusTimer?.cancel();
    isPollingBom.value = true;
    _bomStatusTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      try {
        final statuses = await repository!.fetchBomJobStatuses(
          _pendingBomJobIds.toList(),
        );
        var shouldRefresh = false;
        for (final job in statuses) {
          final id = (job['jobId'] ?? job['bomJobId'] ?? '').toString();
          final status = (job['status'] ?? '').toString().toLowerCase();
          if (id.isNotEmpty && status != 'queued' && status != 'processing') {
            _pendingBomJobIds.remove(id);
            shouldRefresh = true;
          }
        }
        if (shouldRefresh) await _reloadExistingUploads();
        if (_pendingBomJobIds.isEmpty) {
          _bomStatusTimer?.cancel();
          isPollingBom.value = false;
        }
      } catch (_) {
        // A transient poll failure should not hide the already loaded file.
      }
    });
  }

  void _mapExistingFiles(
    Map<String, dynamic>? data, {
    required RxMap<String, Map<String, dynamic>> target,
    required List<String> keys,
  }) {
    final mapped = <String, Map<String, dynamic>>{};
    final rawBuildings = data?['buildings'];
    if (rawBuildings is List) {
      for (final raw in rawBuildings.whereType<Map>()) {
        final building = Map<String, dynamic>.from(raw);
        final id = buildingId(building);
        if (id.isEmpty) continue;
        Map<String, dynamic>? latest;
        for (final key in keys) {
          final value = building[key];
          if (value is List && value.isNotEmpty && value.last is Map) {
            latest = Map<String, dynamic>.from(value.last as Map);
            break;
          }
          if (value is Map) {
            latest = Map<String, dynamic>.from(value);
            break;
          }
        }
        if (latest == null &&
            (building['fileName'] != null || building['fileUrl'] != null)) {
          latest = building;
        }
        if (latest != null) mapped[id] = {...building, ...latest};
      }
    }
    target.assignAll(mapped);
  }

  Map<String, dynamic> _asStringMap(dynamic value) {
    return value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
  }

  Future<T?> _withoutFailure<T>(Future<T?> request) async {
    try {
      return await request;
    } catch (e) {
      if (errorMessage.value.isEmpty) errorMessage.value = e.toString();
      return null;
    }
  }

  void _buildLifecycleStepsFromHistory(String currentStageRaw, List? history) {
    final defaultStageTitles = [
      {'key': 'released_to_plant', 'title': 'Released To Plant'},
      {'key': 'drawings_received', 'title': 'Drawings Received'},
      {'key': 'bom_received', 'title': 'Bom Received'},
      {'key': 'bom_review', 'title': 'Bom Review'},
      {'key': 'material_check', 'title': 'Material Check'},
      {'key': 'production_planning', 'title': 'Production Planning'},
      {'key': 'fabrication_started', 'title': 'Fabrication Started'},
      {'key': 'quality_inspection', 'title': 'Quality Inspection'},
      {'key': 'packing_bundling', 'title': 'Packing Bundling'},
      {'key': 'shipper_prepared', 'title': 'Shipper Prepared'},
      {'key': 'ready_for_delivery', 'title': 'Ready For Delivery'},
      {'key': 'dispatched', 'title': 'Dispatched'},
      {'key': 'delivered', 'title': 'Delivered'},
    ];

    Map<String, String> datesByStage = {};
    if (history != null) {
      for (var item in history) {
        if (item is Map) {
          final stage = (item['stage'] ?? '').toString().toLowerCase();
          final dateStr = _formatDate(
            item['changedAt']?.toString() ?? item['createdAt']?.toString(),
          );
          if (stage.isNotEmpty && dateStr != 'N/A') {
            datesByStage[stage] = dateStr;
          }
        }
      }
    }

    String normalize(String s) =>
        s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

    final normalizedCurrent = normalize(currentStageRaw);
    int currentIdx = defaultStageTitles.indexWhere(
      (s) =>
          normalize(s['key']!) == normalizedCurrent ||
          normalize(s['title']!) == normalizedCurrent,
    );

    if (currentIdx == -1) {
      if (normalizedCurrent.contains('delivered')) {
        currentIdx = 12; // Delivered
      } else if (normalizedCurrent.contains('dispatch')) {
        currentIdx = 11; // Dispatched
      } else if (normalizedCurrent.contains('delivery') ||
          normalizedCurrent.contains('freight')) {
        currentIdx = 10; // Ready For Delivery
      } else if (normalizedCurrent.contains('shipper') ||
          normalizedCurrent.contains('truck')) {
        currentIdx = 9; // Shipper Prepared
      } else if (normalizedCurrent.contains('bundle') ||
          normalizedCurrent.contains('packing')) {
        currentIdx = 8; // Packing Bundling
      } else if (normalizedCurrent.contains('inspect') ||
          normalizedCurrent.contains('quality')) {
        currentIdx = 7; // Quality Inspection
      } else if (normalizedCurrent.contains('fabricat')) {
        currentIdx = 6; // Fabrication Started
      } else if (normalizedCurrent.contains('production') ||
          normalizedCurrent.contains('inproduction')) {
        currentIdx = 5; // Production Planning
      } else if (normalizedCurrent.contains('material')) {
        currentIdx = 4; // Material Check
      } else if (normalizedCurrent.contains('review')) {
        currentIdx = 3; // Bom Review
      } else if (normalizedCurrent.contains('bom')) {
        currentIdx = 2; // Bom Received
      } else if (normalizedCurrent.contains('drawing')) {
        currentIdx = 1; // Drawings Received
      } else {
        currentIdx = 0; // Released to plant
      }
    }

    // Auto-advance based on actual project artifacts if status is behind
    final hasConfirmedBom = buildings.isNotEmpty &&
        buildings.any((b) {
          final f = existingBomFiles[buildingId(b)];
          return f != null && f['isConfirmed'] == true;
        });
    final hasBomUploaded = existingBomFiles.isNotEmpty ||
        buildings.any((b) => existingBomFiles[buildingId(b)] != null);
    final hasDrawings = existingDrawings.isNotEmpty;

    if (hasConfirmedBom && currentIdx < 3) {
      currentIdx = 3; // Bom Review
    } else if (hasBomUploaded && currentIdx < 2) {
      currentIdx = 2; // Bom Received
    } else if (hasDrawings && currentIdx < 1) {
      currentIdx = 1; // Drawings Received
    }

    currentStepIndex.value = currentIdx;

    final fallbackDate = createdOn.value.isNotEmpty && createdOn.value != 'N/A'
        ? createdOn.value
        : _formatDate(DateTime.now().toIso8601String());

    final steps = List.generate(defaultStageTitles.length, (i) {
      final key = defaultStageTitles[i]['key']!;
      final title = defaultStageTitles[i]['title']!;
      final date = datesByStage[key] ?? (i <= currentIdx ? fallbackDate : '');
      final isCompleted = i < currentIdx;
      final isCurrent = i == currentIdx;

      return LifecycleStepModel(
        stepNumber: i + 1,
        title: title,
        date: date,
        isCompleted: isCompleted,
        isCurrent: isCurrent,
      );
    });

    lifecycleSteps.assignAll(steps);
    _updateActiveStepDetails(steps[currentIdx], currentIdx);
  }

  String _parsePhone(dynamic phoneVal) {
    if (phoneVal == null) return 'N/A';
    if (phoneVal is Map) {
      final code = (phoneVal['countryCode'] ?? '').toString();
      final num = (phoneVal['number'] ?? '').toString();
      final full = '$code$num'.trim();
      return full.isNotEmpty ? full : 'N/A';
    }
    final str = phoneVal.toString().trim();
    return str.isNotEmpty ? str : 'N/A';
  }

  String _parseSalesPerson(
    Map<String, dynamic> detailData,
    Map<String, dynamic> leadObj,
  ) {
    final assignedSales =
        detailData['assignedSales'] ?? leadObj['assignedSales'];
    if (assignedSales != null) {
      if (assignedSales is Map) {
        final name = (assignedSales['name'] ?? assignedSales['email'] ?? '')
            .toString();
        if (name.isNotEmpty) return name;
      } else if (assignedSales.toString().isNotEmpty) {
        return assignedSales.toString();
      }
    }
    if (detailData['salesPerson'] != null &&
        detailData['salesPerson'].toString().isNotEmpty) {
      return detailData['salesPerson'].toString();
    }
    return 'N/A';
  }

  String _formatCurrency(dynamic val) {
    if (val == null) return '\$0';
    final numVal = num.tryParse(val.toString());
    if (numVal == null) {
      return val.toString().startsWith('\$') ? val.toString() : '\$$val';
    }
    final formatted = numVal.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return '\$$formatted';
  }

  void _updateActiveStepDetails(LifecycleStepModel step, int index) {
    activeStepTitle.value =
        '${step.title} (Step ${index + 1} of ${lifecycleSteps.length})';
    activeStepDesc.value =
        'Plan Production Schedule, assign resources and determine fabrication priority for this project.';
    final fallbackDate = createdOn.value.isNotEmpty && createdOn.value != 'N/A'
        ? createdOn.value
        : _formatDate(DateTime.now().toIso8601String());
    plannedStartDate.value = step.date.isNotEmpty ? step.date : fallbackDate;
    targetCompletionDate.value = step.date.isNotEmpty ? step.date : fallbackDate;
    assignedPlanner.value =
        salesPerson.value.isNotEmpty && salesPerson.value != 'N/A'
        ? salesPerson.value
        : '—';

    if (index < lifecycleSteps.length - 1) {
      nextStepTitle.value = lifecycleSteps[index + 1].title;
    } else {
      nextStepTitle.value = 'Completed';
    }
  }

  String _formatDate(String? isoString) {
    if (isoString == null || isoString.isEmpty || isoString == 'null') {
      return 'N/A';
    }
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final day = dt.day.toString().padLeft(2, '0');
      final month = dt.month.toString().padLeft(2, '0');
      final yearShort = dt.year.toString().substring(2);
      return '$day/$month/$yearShort';
    } catch (_) {
      return isoString;
    }
  }

  String _formatStatusText(String text) {
    final lower = text.toLowerCase().trim();
    if (lower == 'drawings_received' || lower == 'drawingsreceived') {
      return 'Drawings_received';
    }
    if (lower == 'in_progress') return 'In Progress';
    if (lower == 'approved') return 'Approved';
    if (lower == 'bom_ready') return 'BOM Ready';
    if (lower == 'released_to_plant') return 'Released to Plant';

    final words = text.replaceAll('_', ' ').replaceAll('-', ' ').split(' ');
    return words
        .map(
          (w) => w.isNotEmpty
              ? '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}'
              : '',
        )
        .join(' ')
        .trim();
  }

  String _formatActionName(String action) {
    if (action.isEmpty) return 'Activity';
    final clean = action.replaceAll('_', ' ').replaceAll('.', ' • ');
    final words = clean.split(' ');
    return words
        .map(
          (w) => w.isNotEmpty
              ? '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}'
              : '',
        )
        .join(' ')
        .trim();
  }

  void _loadDefaultData() {
    lifecycleSteps.clear(); invoices.clear(); activities.clear(); notes.clear();
  }

  void _loadDefaultActivities() => activities.clear();

  void selectStep(int index) {
    currentStepIndex.value = index;
    if (index >= 0 && index < lifecycleSteps.length) {
      _updateActiveStepDetails(lifecycleSteps[index], index);
    }
  }

  static const List<String> lifecycleStageKeys = [
    'released_to_plant',
    'drawings_received',
    'bom_received',
    'bom_review',
    'material_check',
    'production_planning',
    'fabrication_started',
    'quality_inspection',
    'packing_bundling',
    'shipper_prepared',
    'ready_for_delivery',
    'dispatched',
    'delivered',
  ];

  Future<void> safeUpdateLifecycle(String stageKey, {String? note}) async {
    if (repository == null || projectId.isEmpty) return;
    try {
      await repository!.updateLifecycle(
        leadId: projectId,
        lifecycleStatus: stageKey,
        note: note,
      );
      await loadProjectDetails();
    } catch (_) {}
  }

  Future<void> advanceLifecycleTo(String targetStageKey) async {
    final targetIdx = lifecycleStageKeys.indexOf(targetStageKey);
    if (targetIdx == -1) return;
    if (currentStepIndex.value < targetIdx) {
      await safeUpdateLifecycle(targetStageKey);
    }
  }

  Future<bool> updateStepStatus(int newIndex, {String? note}) async {
    if (repository == null ||
        projectId.isEmpty ||
        newIndex < 0 ||
        newIndex >= lifecycleStageKeys.length) {
      errorMessage.value = 'Unable to update this project step.';
      return false;
    }

    isUpdatingLifecycle.value = true;
    errorMessage.value = '';
    try {
      await repository!.updateLifecycle(
        leadId: projectId,
        lifecycleStatus: lifecycleStageKeys[newIndex],
        note: note,
      );
      if (note != null && note.trim().isNotEmpty) {
        notes.insert(0, note.trim());
      }
      await loadProjectDetails();
      return true;
    } catch (e) {
      errorMessage.value = e.toString();
      return false;
    } finally {
      isUpdatingLifecycle.value = false;
    }
  }

  Future<bool> addNewNote(String title, String content) async {
    final trimmedContent = content.trim();
    if (repository == null || projectId.isEmpty || trimmedContent.isEmpty) {
      errorMessage.value = trimmedContent.isEmpty
          ? 'Please enter a note.'
          : 'Project id is missing.';
      return false;
    }

    isAddingNote.value = true;
    errorMessage.value = '';
    try {
      final note = title.trim().isEmpty
          ? trimmedContent
          : '${title.trim()}: $trimmedContent';
      await repository!.addNote(leadId: projectId, note: note);
      await loadProjectDetails();
      return true;
    } catch (e) {
      errorMessage.value = e.toString();
      return false;
    } finally {
      isAddingNote.value = false;
    }
  }
}
