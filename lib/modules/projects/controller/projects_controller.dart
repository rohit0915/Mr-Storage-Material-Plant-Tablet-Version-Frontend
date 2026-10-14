import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/services/file_export_service.dart';
import '../../../app/services/plant_socket_service.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../model/projects_model.dart';
import '../repository/projects_repository.dart';

class ProjectsController extends GetxController {
  final ProjectsRepository? repository;

  ProjectsController({this.repository});

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  final RxList<ProjectStatModel> projectStats = <ProjectStatModel>[].obs;
  final List<ProjectItemModel> allProjectItems = [];
  final RxList<ProjectItemModel> projectItems = <ProjectItemModel>[].obs;

  // Filter Selection States (Matching Web UI: Select Customer, Building types, All Lifecycle Statuses)
  final RxString selectedProjectFilter = 'Select Project'.obs;
  final RxString selectedCustomerFilter = 'Select Customer'.obs;
  final RxString selectedBuildingTypeFilter = 'All Building Types'.obs;
  final RxString selectedStatusFilter = 'All Lifecycle Status'.obs;

  // Dynamic Filter Options Lists
  final RxList<String> projectOptions = <String>['Select Project'].obs;
  final RxList<String> customerOptions = <String>['Select Customer'].obs;
  static const List<String> defaultBuildingTypes = [
    'All Building Types',
    'Arch Buildings',
    'Warehouses',
    'Aviation',
    'Commercial',
    'Carports',
    'Sales Storage',
    'Workshops',
    'Barndominiums',
    'Agricultural',
    'Garages',
  ];
  final RxList<String> buildingTypeOptions =
      <String>[...defaultBuildingTypes].obs;
  final RxList<String> statusOptions = <String>[
    'All Lifecycle Status',
    'Released to Plant',
    'Drawings Received',
    'BOM Received',
    'BOM Review',
    'Material Check',
    'Production Planning',
    'Fabrication Started',
    'Quality Inspection',
    'Packing Bundling',
    'Shipper Prepared',
    'Ready for Delivery',
    'Dispatched',
    'Delivered',
  ].obs;

  final RxBool selectAllRows = false.obs;
  StreamSubscription<PlantSocketEvent>? _socketSubscription;

  // Pagination
  final currentPage = 1.obs;
  final rowsPerPage = 10.obs;

  int get totalPages => (projectItems.length / rowsPerPage.value).ceil() == 0
      ? 1
      : (projectItems.length / rowsPerPage.value).ceil();

  List<ProjectItemModel> get paginatedProjectItems {
    final start = (currentPage.value - 1) * rowsPerPage.value;
    final end = start + rowsPerPage.value;
    if (start >= projectItems.length) return [];
    return projectItems.sublist(
      start,
      end > projectItems.length ? projectItems.length : end,
    );
  }

  void changePage(int page) {
    if (page < 1 || page > totalPages) return;
    currentPage.value = page;
  }

  void changeRowsPerPage(int rows) {
    rowsPerPage.value = rows;
    currentPage.value = 1;
  }

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<PlantSocketService>()) {
      _socketSubscription = Get.find<PlantSocketService>().listenFor({
        'project_assigned',
        'new_project_assigned',
        'project_created',
      }, (_) => loadProjectsData());
    }
    loadProjectsData();
  }

  @override
  void onClose() {
    _socketSubscription?.cancel();
    super.onClose();
  }

  Future<void> loadProjectsData() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      if (repository != null) {
        final results = await Future.wait([
          repository!.fetchProjectStats(),
          repository!.fetchProjects(limit: 100),
        ]);

        final statsData = results[0];
        final projectsData = results[1];

        // 1. Map stats
        final total =
            statsData?['totalProjects'] ?? projectsData?['total'] ?? 0;
        final active = statsData?['activeProjects'] ?? 0;
        final pending = statsData?['pendingCustomerApproval'] ?? 0;
        final cancelled = statsData?['cancelledProjects'] ?? 0;

        projectStats.assignAll([
          ProjectStatModel(
            title: 'Total Projects',
            count: total.toString(),
            iconData: Icons.person_add_outlined,
            backgroundColor: AppColors.totalProjectsCard,
          ),
          ProjectStatModel(
            title: 'Active Projects',
            count: active.toString(),
            iconData: Icons.check_box_outlined,
            backgroundColor: AppColors.inProductionCard,
          ),
          ProjectStatModel(
            title: 'Pending Customer Approval',
            count: pending.toString(),
            iconData: Icons.monetization_on_outlined,
            backgroundColor: AppColors.readyToDispatchCard,
          ),
          ProjectStatModel(
            title: 'Canceled Projects',
            count: cancelled.toString(),
            iconData: Icons.show_chart,
            backgroundColor: AppColors.pendingApprovalCard,
          ),
        ]);

        // 2. Map project items list
        if (projectsData != null && projectsData['projects'] is List) {
          final List list = projectsData['projects'];
          final mappedItems = list.map((item) {
            final leadId = (item['_id'] ?? item['id'] ?? item['jobId'] ?? '')
                .toString();
            final name = (item['projectName'] ?? 'Project').toString();
            final jobIdStr = (item['jobId'] ?? item['job_id'] ?? '').toString();

            // Extract building types from all sources (direct, lead/project map, buildings list, project name)
            final extracted = _extractBuildingTypes(
              item as Map<String, dynamic>,
              name,
            );
            final primaryBType = extracted.primaryType;
            final allBTypes = extracted.allTypes;

            final location = (item['location'] ?? 'Texas').toString();

            // Subtitle should display Job ID (e.g., PRO-008) matching Web UI
            final subtitle = jobIdStr.isNotEmpty
                ? jobIdStr
                : (primaryBType.isNotEmpty ? '$primaryBType . $location' : location);

            final client =
                (item['clientName'] ??
                        item['customer']?['firstName'] ??
                        'Customer')
                    .toString();
            final buildingsCount =
                (item['numberOfBuildings'] ?? item['buildings']?.length ?? 1)
                    .toString();

            // Format currency with commas e.g. $600,000
            final val = _formatCurrency(item['quoteValue']);

            // Dynamic chat / unread count from API
            final unreadMsg =
                item['unreadMessagesCount'] ??
                item['unreadCount'] ??
                item['chatCount'] ??
                item['messagesCount'] ??
                0;

            final statusLabel = _parseStatus(item);
            ProjectStatusType statusType =
                ProjectStatusType.shipperFileReceived;
            if (statusLabel == 'Approved') {
              statusType = ProjectStatusType.approved;
            } else if (statusLabel == 'BOM Ready') {
              statusType = ProjectStatusType.bomReady;
            }

            final clientMap = item['customer'] is Map
                ? item['customer'] as Map
                : (item['client'] is Map
                    ? item['client'] as Map
                    : (item['lead'] is Map && item['lead']['customer'] is Map
                        ? item['lead']['customer'] as Map
                        : null));
            final rawCustId = (item['customerId'] ??
                    (item['customer'] is Map ? item['customer']['_id'] : null) ??
                    clientMap?['_id'] ??
                    item['customer_id'] ??
                    item['clientId'] ??
                    item['client_id'] ??
                    item['userId'] ??
                    clientMap?['id'] ??
                    clientMap?['userId'] ??
                    clientMap?['customerId'] ??
                    (item['lead'] is Map ? item['lead']['customerId'] : null) ??
                    '')
                .toString();
            final custId = (rawCustId != client && rawCustId != 'null') ? rawCustId : '';

            return ProjectItemModel(
              id: leadId,
              projectName: name,
              projectSubtitle: subtitle,
              customerName: client,
              customerAvatarInitial: client.isNotEmpty
                  ? client[0].toUpperCase()
                  : 'C',
              buildingsCount: buildingsCount,
              status: statusLabel,
              statusType: statusType,
              projectValue: val,
              chatCount: unreadMsg.toString(),
              buildingType: primaryBType,
              buildingTypes: allBTypes,
              customerId: custId,
            );
          }).toList();

          allProjectItems.clear();
          allProjectItems.addAll(mappedItems);

          // Build dynamic filter dropdown options
          final prjNames = {
            'Select Project',
            'All',
            ...mappedItems.map((e) => e.projectName),
          }.toList();
          final custNames = {
            'Select Customer',
            'All',
            ...mappedItems.map((e) => e.customerName),
          }.toList();

          // Preserve standard options and append any extra custom building types from API
          final dynamicBTypes = <String>{
            ...defaultBuildingTypes,
            ...mappedItems.map((e) => e.buildingType).where((t) => t.isNotEmpty),
            ...mappedItems.expand((e) => e.buildingTypes).where((t) => t.isNotEmpty),
          }.toList();

          projectOptions.assignAll(prjNames);
          customerOptions.assignAll(custNames);
          buildingTypeOptions.assignAll(dynamicBTypes);

          applyFilters();
        } else {
          allProjectItems.clear();
          projectItems.clear();
        }
      }
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  String _formatCurrency(dynamic val) {
    if (val == null) return '\$0';
    final numVal = num.tryParse(val.toString());
    if (numVal == null)
      return val.toString().startsWith('\$') ? val.toString() : '\$$val';
    final formatted = numVal.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return '\$$formatted';
  }

  String _parseStatus(Map<String, dynamic> item) {
    final drawingStatus = (item['drawingStatus'] ?? '')
        .toString()
        .toLowerCase();
    if (drawingStatus == 'drawings_received' ||
        drawingStatus == 'drawingsreceived') {
      return 'Drawings Received';
    }

    final lifecycle = (item['lifecycleStatus'] ?? '').toString().toLowerCase();
    if (lifecycle == 'released_to_plant') return 'Released to Plant';
    if (lifecycle == 'converted_to_po' ||
        (item['status'] ?? '').toString().toLowerCase() == 'converted_to_po') {
      return 'Converted To Po';
    }

    if (drawingStatus == 'approved') return 'Approved';
    if (drawingStatus == 'rejected') return 'Drawing Rejected';
    if (drawingStatus == 'revision_sent') return 'Pending Revision';

    if (item['status'] != null && item['status'].toString().isNotEmpty) {
      return _formatStatusText(item['status'].toString());
    }

    final bomStatus = (item['bomStatus'] ?? '').toString().toLowerCase();
    if (bomStatus.contains('ready') || bomStatus.contains('complete')) {
      return 'BOM Ready';
    }

    if (lifecycle.isNotEmpty) {
      return _formatStatusText(lifecycle);
    }

    return 'Released to Plant';
  }

  String _formatStatusText(String text) {
    final lower = text.toLowerCase().trim();
    if (lower == 'approved') return 'Approved';
    if (lower == 'drawings_received') return 'Drawings Received';
    if (lower == 'converted_to_po') return 'Converted To Po';
    if (lower == 'released_to_plant') return 'Released to Plant';
    if (lower == 'bom_ready' || lower == 'bomready') return 'BOM Ready';
    if (lower == 'drawing_rejected' || lower == 'rejected')
      return 'Drawing Rejected';
    if (lower == 'pending_revision' || lower == 'revision_sent')
      return 'Pending Revision';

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

  void onSelectProjectFilter(String value) {
    selectedProjectFilter.value = value;
    applyFilters();
  }

  void onSelectCustomerFilter(String value) {
    selectedCustomerFilter.value = value;
    applyFilters();
  }

  void onSelectBuildingTypeFilter(String value) {
    selectedBuildingTypeFilter.value = value;
    applyFilters();
  }

  void onSelectStatusFilter(String value) {
    selectedStatusFilter.value = value;
    applyFilters();
  }

  void applyFilters() {
    List<ProjectItemModel> filtered = List.from(allProjectItems);

    // 1. Project Filter
    final prj = selectedProjectFilter.value.trim().toLowerCase();
    if (prj != 'select project' && prj != 'all') {
      filtered = filtered.where((item) {
        final pName = item.projectName.trim().toLowerCase();
        return pName == prj || pName.contains(prj) || prj.contains(pName);
      }).toList();
    }

    // 2. Customer Filter
    final cust = selectedCustomerFilter.value.trim().toLowerCase();
    if (cust != 'select customer' && cust != 'all') {
      filtered = filtered.where((item) {
        final cName = item.customerName.trim().toLowerCase();
        return cName == cust || cName.contains(cust) || cust.contains(cName);
      }).toList();
    }

    // 3. Building Type Filter
    final bType = selectedBuildingTypeFilter.value.trim().toLowerCase();
    if (bType != 'all building types' &&
        bType != 'all' &&
        bType != 'building types' &&
        bType.isNotEmpty) {
      filtered = filtered.where((item) {
        return _matchesBuildingType(item, bType);
      }).toList();
    }

    // 4. Status Filter
    final stat = selectedStatusFilter.value.trim().toLowerCase();
    if (stat != 'all lifecycle status' &&
        stat != 'all lifecycle statuses' &&
        stat != 'select status' &&
        stat != 'all') {
      filtered = filtered.where((item) {
        final st = item.status.trim().toLowerCase();
        return st.contains(stat) || stat.contains(st);
      }).toList();
    }

    projectItems.assignAll(filtered);
    projectItems.refresh();
    selectAllRows.value = false;
    currentPage.value = 1;
  }

  bool get hasActiveFilters {
    final cust = selectedCustomerFilter.value.trim().toLowerCase();
    final isCustActive = cust != 'select customer' && cust != 'all';
    final bType = selectedBuildingTypeFilter.value.trim().toLowerCase();
    final isBTypeActive = bType != 'all building types' &&
        bType != 'all' &&
        bType != 'building types' &&
        bType.isNotEmpty;
    final stat = selectedStatusFilter.value.trim().toLowerCase();
    final isStatActive = stat != 'all lifecycle status' &&
        stat != 'all lifecycle statuses' &&
        stat != 'select status' &&
        stat != 'all';
    final prj = selectedProjectFilter.value.trim().toLowerCase();
    final isPrjActive = prj != 'select project' && prj != 'all';
    return isCustActive || isBTypeActive || isStatActive || isPrjActive;
  }

  void resetFilters() {
    selectedProjectFilter.value = 'Select Project';
    selectedCustomerFilter.value = 'Select Customer';
    selectedBuildingTypeFilter.value = 'All Building Types';
    selectedStatusFilter.value = 'All Lifecycle Status';
    applyFilters();
  }

  void toggleSelectAll(bool? val) {
    final newValue = val ?? false;
    selectAllRows.value = newValue;
    for (var item in projectItems) {
      item.isSelected = newValue;
    }
    projectItems.refresh();
  }

  void toggleRowSelect(int index) {
    final actualIndex = ((currentPage.value - 1) * rowsPerPage.value) + index;
    if (actualIndex >= projectItems.length) return;

    projectItems[actualIndex].isSelected =
        !projectItems[actualIndex].isSelected;
    selectAllRows.value = projectItems.every((item) => item.isSelected);
    projectItems.refresh();
  }

  Future<void> exportProjectsData() async {
    final selectedItems = projectItems
        .where((item) => item.isSelected)
        .toList();
    final itemsToExport = selectedItems.isNotEmpty
        ? selectedItems
        : projectItems;

    if (itemsToExport.isEmpty) {
      CommonSnackbar.showWarning(
        title: 'Export Warning',
        message: 'No project data available to export.',
      );
      return;
    }

    try {
      final rows = <List<dynamic>>[
        const [
          'Job ID',
          'Project Name',
          'Customer Name',
          'Buildings',
          'Status',
          'Project Value',
        ],
        ...itemsToExport.map(
          (item) => [
            item.projectSubtitle,
            item.projectName,
            item.customerName,
            item.buildingsCount,
            item.status,
            item.projectValue,
          ],
        ),
      ];

      await FileExportService.saveCsv(
        fileName: 'projects_export_${DateTime.now().millisecondsSinceEpoch}',
        rows: rows,
      );

      CommonSnackbar.showSuccess(
        title: 'Export Successful',
        message: '${itemsToExport.length} project(s) exported successfully.',
      );
    } catch (e) {
      CommonSnackbar.showError(title: 'Export Failed', message: e.toString());
    }
  }

  Future<void> importCsv() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (result.isNotEmpty) {
        final fileName = result.first.name;
        CommonSnackbar.showSuccess(
          title: 'Import CSV',
          message: 'Selected "$fileName" for import.',
        );
      }
    } catch (e) {
      CommonSnackbar.showError(title: 'Import Failed', message: e.toString());
    }
  }

  // --- Building Type Matching & Extraction Helpers ---

  _ExtractedBuildingTypes _extractBuildingTypes(
    Map<String, dynamic> item,
    String projectName,
  ) {
    final Set<String> collected = {};

    void addIfValid(dynamic val) {
      if (val == null) return;
      final s = val.toString().trim();
      if (s.isNotEmpty &&
          s.toLowerCase() != 'null' &&
          s.toLowerCase() != 'undefined' &&
          s != 'N/A' &&
          s != '—') {
        collected.add(s);
      }
    }

    // 1. Direct fields
    addIfValid(item['buildingType']);
    addIfValid(item['building_type']);
    addIfValid(item['type']);
    addIfValid(item['category']);

    // 2. Nested lead or project maps
    if (item['lead'] is Map) {
      final lead = item['lead'] as Map;
      addIfValid(lead['buildingType']);
      addIfValid(lead['building_type']);
      addIfValid(lead['type']);
      addIfValid(lead['category']);
    }
    if (item['project'] is Map) {
      final proj = item['project'] as Map;
      addIfValid(proj['buildingType']);
      addIfValid(proj['building_type']);
      addIfValid(proj['type']);
      addIfValid(proj['category']);
    }
    if (item['building'] is Map) {
      final b = item['building'] as Map;
      addIfValid(b['buildingType']);
      addIfValid(b['building_type']);
      addIfValid(b['type']);
      addIfValid(b['category']);
      addIfValid(b['name']);
    }

    // 3. Buildings array
    if (item['buildings'] is List) {
      for (final b in (item['buildings'] as List)) {
        if (b is Map) {
          addIfValid(b['buildingType']);
          addIfValid(b['building_type']);
          addIfValid(b['type']);
          addIfValid(b['category']);
          addIfValid(b['model']);
          addIfValid(b['name']);
        } else if (b is String) {
          addIfValid(b);
        }
      }
    }

    // 4. Clues in projectName if building type not explicitly given or for cross-referencing
    final lowerName = projectName.toLowerCase();
    if (lowerName.contains('storage')) collected.add('Sales Storage');
    if (lowerName.contains('warehouse')) collected.add('Warehouses');
    if (lowerName.contains('workshop')) collected.add('Workshops');
    if (lowerName.contains('garage')) collected.add('Garages');
    if (lowerName.contains('carport')) collected.add('Carports');
    if (lowerName.contains('barndominium') || lowerName.contains('barndo')) {
      collected.add('Barndominiums');
    }
    if (lowerName.contains('commercial')) collected.add('Commercial');
    if (lowerName.contains('aviation') || lowerName.contains('hangar')) {
      collected.add('Aviation');
    }
    if (lowerName.contains('arch')) collected.add('Arch Buildings');
    if (lowerName.contains('agri') || lowerName.contains('farm')) {
      collected.add('Agricultural');
    }

    final allList = collected.toList();
    final primary = allList.isNotEmpty ? allList.first : '';
    return _ExtractedBuildingTypes(primaryType: primary, allTypes: allList);
  }

  bool _matchesBuildingType(ProjectItemModel item, String selectedFilter) {
    final filter = selectedFilter.trim().toLowerCase();
    if (filter.isEmpty ||
        filter == 'all building types' ||
        filter == 'all' ||
        filter == 'building types' ||
        filter.startsWith('select')) {
      return true;
    }

    final targets = <String>{
      item.buildingType,
      ...item.buildingTypes,
      item.projectSubtitle,
      item.projectName,
    }.where((s) => s.trim().isNotEmpty).map((s) => s.trim().toLowerCase()).toList();

    for (final target in targets) {
      if (_isBuildingTypeMatch(target, filter)) {
        return true;
      }
    }
    return false;
  }

  bool _isBuildingTypeMatch(String target, String filter) {
    if (target == filter) return true;
    if (target.contains(filter) || filter.contains(target)) return true;

    final normTarget = _normalizeBuildingWord(target);
    final normFilter = _normalizeBuildingWord(filter);
    if (normTarget == normFilter) return true;
    if (normTarget.contains(normFilter) || normFilter.contains(normTarget)) {
      return true;
    }

    // Check words in filter against target
    final filterWords = filter
        .split(RegExp(r'[\s_/-]+'))
        .where((w) => w.length > 2)
        .toList();
    for (final word in filterWords) {
      final normWord = _normalizeBuildingWord(word);
      if (normWord == 'building' ||
          normWord == 'buildings' ||
          normWord == 'type' ||
          normWord == 'types') {
        continue;
      }
      if (normTarget.contains(normWord) || normWord.contains(normTarget)) {
        return true;
      }
      if (target.contains(word) || word.contains(target)) {
        return true;
      }
    }

    // Check words in target against filter
    final targetWords = target
        .split(RegExp(r'[\s_/-]+'))
        .where((w) => w.length > 2)
        .toList();
    for (final word in targetWords) {
      final normWord = _normalizeBuildingWord(word);
      if (normWord == 'building' ||
          normWord == 'buildings' ||
          normWord == 'type' ||
          normWord == 'types') {
        continue;
      }
      if (normFilter.contains(normWord) || normFilter.contains(normWord)) {
        return true;
      }
      if (filter.contains(word) || word.contains(filter)) {
        return true;
      }
    }

    if (_isSynonymMatch(normTarget, normFilter)) {
      return true;
    }

    return false;
  }

  String _normalizeBuildingWord(String word) {
    String w = word.trim().toLowerCase();
    if (w.endsWith('ies') && w.length > 4) {
      w = '${w.substring(0, w.length - 3)}y';
    } else if (w.endsWith('es') && w.length > 4) {
      w = w.substring(0, w.length - 2);
    } else if (w.endsWith('s') && !w.endsWith('ss') && w.length > 3) {
      w = w.substring(0, w.length - 1);
    }
    return w;
  }

  bool _isSynonymMatch(String target, String filter) {
    if ((target.contains('storage') || target.contains('sale')) &&
        (filter.contains('storage') || filter.contains('sale'))) {
      return true;
    }
    if (target.startsWith('agri') && filter.startsWith('agri')) {
      return true;
    }
    if ((target.contains('aviation') ||
            target.contains('hangar') ||
            target.contains('aircraft')) &&
        (filter.contains('aviation') ||
            filter.contains('hangar') ||
            filter.contains('aircraft'))) {
      return true;
    }
    if (target.contains('barndo') && filter.contains('barndo')) {
      return true;
    }
    return false;
  }
}

class _ExtractedBuildingTypes {
  final String primaryType;
  final List<String> allTypes;

  const _ExtractedBuildingTypes({
    required this.primaryType,
    required this.allTypes,
  });
}
