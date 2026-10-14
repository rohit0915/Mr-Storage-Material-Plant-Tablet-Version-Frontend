import 'dart:async';

import 'package:get/get.dart';
import '../../../app/services/plant_socket_service.dart';
import '../model/uploaded_bom_files_model.dart';
import '../repository/uploaded_bom_files_repository.dart';

class UploadedBomFilesController extends GetxController {
  final UploadedBomFilesRepository repository;

  UploadedBomFilesController({required this.repository});

  final searchQuery = ''.obs;
  final isTableLoading = false.obs;
  Worker? searchWorker;
  int requestVersion = 0;
  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;
  final RxList<UploadedBomFileModel> bomFilesList =
      <UploadedBomFileModel>[].obs;
  final RxString selectedSort = 'Oldest'.obs; // Default to Oldest based on screenshot
  final RxString selectedFilterProject = 'Filter All Projects'.obs;
  final RxList<String> availableProjects = <String>['Filter All Projects'].obs;
  final RxSet<String> masterProjectNames = <String>{}.obs;
  final RxInt selectedRowsPerPage = 10.obs;
  final RxInt currentPage = 1.obs;
  final RxInt totalItems = 0.obs;

  List<UploadedBomFileModel> get filteredBomFilesList {
    var list = bomFilesList.toList();

    final filter = selectedFilterProject.value.trim();
    if (filter.isNotEmpty && filter != 'Filter All Projects') {
      final filterLower = filter.toLowerCase();
      list = list.where((item) {
        final pName = item.project.trim().toLowerCase();
        return pName == filterLower || pName.contains(filterLower);
      }).toList();
    }

    final q = searchQuery.value.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((item) {
        final pName = item.project.trim().toLowerCase();
        final status = item.status.trim().toLowerCase();
        return pName.contains(q) || status.contains(q);
      }).toList();
    }

    return list;
  }

  final RxInt totalProjects = 0.obs;
  final RxInt pendingUpload = 0.obs;
  final RxInt readyForShipper = 0.obs;
  final RxInt issuesDetected = 0.obs;
  StreamSubscription<PlantSocketEvent>? _socketSubscription;

  @override
  void onInit() {
    super.onInit();
    searchWorker = debounce(searchQuery, (_) {
      currentPage.value = 1;
      loadBomFiles(isSearchOrFilter: true);
    }, time: const Duration(milliseconds: 500));
    if (Get.isRegistered<PlantSocketService>()) {
      _socketSubscription = Get.find<PlantSocketService>().listenFor({
        'project_assigned',
        'bom_extraction_complete',
        'bom_extraction_failed',
        'bom_review_complete',
      }, (_) => loadBomFiles(isSearchOrFilter: true));
    }
    loadBomFiles();
    loadFilterProjects();
  }

  Future<void> loadFilterProjects() async {
    try {
      final names = await repository.fetchAllProjectNames();
      if (names.isNotEmpty) {
        masterProjectNames.addAll(names);
        final uniqueProjects = masterProjectNames.toList()..sort();
        availableProjects.assignAll(['Filter All Projects', ...uniqueProjects]);
      }
    } catch (_) {}
  }

  @override
  void onClose() {
    searchWorker?.dispose();
    _socketSubscription?.cancel();
    super.onClose();
  }

  Future<void> loadBomFiles({bool isSearchOrFilter = false}) async {
    final version = ++requestVersion;
    if (isSearchOrFilter || bomFilesList.isNotEmpty) {
      isTableLoading.value = true;
    } else {
      isLoading.value = true;
    }
    errorMessage.value = '';
    try {
      final results = await Future.wait([
        repository.fetchStats(),
        repository.fetchProjects(
          search: searchQuery.value,
          page: currentPage.value,
          limit: selectedRowsPerPage.value,
          sort: selectedSort.value,
          filter: selectedFilterProject.value,
        ),
      ]);
      if (version != requestVersion) return;
      final stats = results[0];
      final data = results[1];

      final tProjects = _toInt(
        stats['totalBomFilesUploaded'] ??
            stats['totalProjects'] ??
            stats['total'] ??
            stats['totalBomFiles'],
      );
      final pUpload = _toInt(
        stats['pendingUploads'] ??
            stats['pendingUpload'] ??
            stats['pendingExtraction'] ??
            stats['pending'],
      );
      final rShipper = _toInt(
        stats['readyForShipper'] ?? stats['readyForReview'] ?? stats['ready'],
      );
      final iDetected = _toInt(stats['issuesDetected'] ?? stats['issues'] ?? 0);

      totalProjects.value = tProjects;
      pendingUpload.value = pUpload;
      readyForShipper.value = rShipper;
      issuesDetected.value = iDetected;
      totalItems.value = _toInt(data['total']);

      final projects = data['projects'] is List
          ? data['projects'] as List
          : const [];

      if (projects.isNotEmpty) {
        bomFilesList.assignAll(
          projects.whereType<Map>().map((raw) {
            final item = Map<String, dynamic>.from(raw);
            final lead = _map(item['lead']);
            final id = (item['bomJobId'] ??
                    item['jobId'] ??
                    item['bomId'] ??
                    item['_id'] ??
                    item['id'] ??
                    '')
                .toString();
            final projectId =
                (item['leadId'] ??
                        lead['_id'] ??
                        item['projectId'] ??
                        item['_id'] ??
                        '')
                    .toString();

            final projectSnapshot = _map(item['projectSnapshot']);
            final pName =
                (item['projectName'] ??
                        projectSnapshot['projectName'] ??
                        projectSnapshot['name'] ??
                        lead['projectName'] ??
                        'Project')
                    .toString();
            final rawDate =
                item['uploadedAt'] ??
                item['updatedAt'] ??
                item['createdAt'] ??
                item['date'] ??
                lead['createdAt'];
            final rawStatus =
                (item['fileStatus'] ??
                        item['status'] ??
                        item['bomStatus'] ??
                        item['extractionStatus'] ??
                        'pending')
                    .toString();

            final bNumber = item['buildingNumber'] ?? (item['building'] is Map ? item['building']['buildingNumber'] : null) ?? '';
            final bName = (item['buildingName'] ??
                    (item['building'] is Map ? item['building']['buildingName'] ?? item['building']['name'] : null) ??
                    (bNumber.toString().isNotEmpty ? 'Building -$bNumber' : ''))
                .toString();
            final clientMap = _map(item['client'] ?? lead['client'] ?? lead['customer'] ?? item['customer']);
            final customer = (item['customerName'] ??
                    item['clientName'] ??
                    clientMap['name'] ??
                    clientMap['firstName'] ??
                    projectSnapshot['customerName'] ??
                    projectSnapshot['clientName'] ??
                    lead['customerName'] ??
                    lead['clientName'] ??
                    '')
                .toString();
            final pJobId = (item['jobId'] ??
                    item['projectJobId'] ??
                    projectSnapshot['jobId'] ??
                    lead['jobId'] ??
                    lead['job_id'] ??
                    '')
                .toString();

            return UploadedBomFileModel(
              id: id,
              projectId: projectId,
              project: pName,
              uploadDate: _formatDate(rawDate),
              items: _toInt(
                item['itemCount'] ?? item['totalItems'] ?? item['itemsCount'],
              ),
              status: rawStatus,
              buildingName: bName,
              customer: customer,
              jobId: pJobId,
            );
          }),
        );

        for (final file in bomFilesList) {
          if (file.project.isNotEmpty) {
            masterProjectNames.add(file.project);
          }
        }
        final uniqueProjects = masterProjectNames.toList()..sort();
        availableProjects.assignAll(['Filter All Projects', ...uniqueProjects]);

        // Apply local sort just in case the backend ignores it
        int compareDates(String d1, String d2) {
          DateTime parse(String dateStr) {
            try {
              final parts = dateStr.split(RegExp(r'[ ,]+'));
              if (parts.length == 3) {
                final monthStr = parts[0];
                final day = int.tryParse(parts[1]) ?? 1;
                final year = int.tryParse(parts[2]) ?? 2000;
                final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                final month = months.indexOf(monthStr) + 1;
                return DateTime(year, month > 0 ? month : 1, day);
              }
            } catch (_) {}
            return DateTime(2000);
          }
          return parse(d1).compareTo(parse(d2));
        }

        if (selectedSort.value == 'Oldest') {
          bomFilesList.sort((a, b) => compareDates(a.uploadDate, b.uploadDate));
        } else {
          bomFilesList.sort((a, b) => compareDates(b.uploadDate, a.uploadDate));
        }

      } else {
        bomFilesList.clear();
      }
    } catch (e) {
      if (version != requestVersion) return;
      bomFilesList.clear();
      totalItems.value = 0;
      errorMessage.value = e.toString();
    } finally {
      if (version == requestVersion) {
        isLoading.value = false;
        isTableLoading.value = false;
      }
    }
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : {};
  int _toInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  String _formatDate(dynamic value) {
    if (value != null &&
        value.toString().isNotEmpty &&
        value.toString() != 'null') {
      final raw = value.toString();
      final dt = DateTime.tryParse(raw)?.toLocal();
      if (dt != null) {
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
        return '${months[dt.month - 1]} ${dt.day.toString().padLeft(2, '0')}, ${dt.year}';
      }
      if (raw.contains('Jan') ||
          raw.contains('Feb') ||
          raw.contains('Mar') ||
          raw.contains('Apr') ||
          raw.contains('May') ||
          raw.contains('Jun') ||
          raw.contains('Jul') ||
          raw.contains('Aug') ||
          raw.contains('Sep') ||
          raw.contains('Oct') ||
          raw.contains('Nov') ||
          raw.contains('Dec')) {
        return raw;
      }
    }

    return '-';
  }

  void toggleSelectAll(bool? val) {
    for (final item in filteredBomFilesList) {
      item.isSelected = val ?? false;
    }
    bomFilesList.refresh();
  }

  void toggleSelectItem(UploadedBomFileModel item, bool? val) {
    item.isSelected = val ?? false;
    bomFilesList.refresh();
  }
}
