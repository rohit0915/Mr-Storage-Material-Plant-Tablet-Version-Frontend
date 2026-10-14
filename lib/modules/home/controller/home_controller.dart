import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/services/plant_socket_service.dart';
import '../../../app/services/shared_pref_service.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/utils/app_icons.dart';
import '../../../app/utils/app_logger.dart';
import '../model/dashboard_models.dart';
import '../repository/home_repository.dart';

class HomeController extends GetxController {
  final HomeRepository repository;

  HomeController({required this.repository});
  StreamSubscription<PlantSocketEvent>? _socketSubscription;

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxString selectedDrawerItem = 'Dashboard'.obs;
  final RxString selectedTimeFilter = 'month'.obs;


  String get timeFilterLabel {
    switch (selectedTimeFilter.value) {
      case 'today':
        return 'Today';
      case 'week':
        return 'This Week';
      case 'month':
      default:
        return 'This Month';
    }
  }

  Map<String, dynamic>? _lastDashboardData;
  Map<String, dynamic>? _lastBomStats;
  Map<String, dynamic>? _lastShipperStats;
  Map<String, dynamic>? _lastDeliveriesStats;
  Map<String, dynamic>? _lastProjectStats;
  List<Map<String, dynamic>>? _lastProjectsList;

  void changeTimeFilter(String filter) {
    if (filter != 'today' && filter != 'week' && filter != 'month') return;
    AppLogger.info('[Dashboard:Filter] Changing filter from "${selectedTimeFilter.value}" to "$filter"');
    selectedTimeFilter.value = filter;
    isFilterLoading.value = true;

    if (_lastDashboardData != null) {
      final filterKey = filter == 'today'
          ? 'productionOverviewToday'
          : (filter == 'week'
              ? 'productionOverviewWeek'
              : 'productionOverviewMonth');
      final po = _lastDashboardData!['productionOverview'];
      final poFilter = po is Map ? (po['filter'] ?? '').toString().toLowerCase() : '';
      final hasMatchingData = (poFilter.isNotEmpty && poFilter == filter.toLowerCase()) ||
          (_lastDashboardData![filterKey] is Map && (_lastDashboardData![filterKey] as Map).isNotEmpty);

      if (hasMatchingData) {
        AppLogger.info('[Dashboard:Filter] Applying in-memory payload for filter="$filter"');
        _applyDashboardData(
          data: _lastDashboardData!,
          bomStats: _lastBomStats,
          shipperStats: _lastShipperStats,
          deliveriesStats: _lastDeliveriesStats,
          projectStats: _lastProjectStats,
          projectsList: _lastProjectsList,
          currentFilter: filter,
        );
      }
    }

    final cached = _loadFromCache(filter);
    if (cached) {
      AppLogger.info('[Dashboard:Filter] Loaded cached storage data for filter="$filter"');
    }
    loadDashboardData(silent: cached);
  }

  // Filter loading state for immediate UI feedback
  final RxBool isFilterLoading = false.obs;

  // Rx Data Lists
  final RxList<TopMetricModel> topMetrics = <TopMetricModel>[].obs;
  final RxList<ProductionOverviewModel> productionOverviewItems =
      <ProductionOverviewModel>[].obs;
  final RxList<ShipperFileReceivedModel> shipperFiles =
      <ShipperFileReceivedModel>[].obs;
  final RxList<PlantAlertModel> plantAlerts = <PlantAlertModel>[].obs;
  final RxList<FreightCarrierModel> freightCarriers =
      <FreightCarrierModel>[].obs;
  final RxList<RecentShipperFileCardModel> recentShipperCards =
      <RecentShipperFileCardModel>[].obs;
  final RxList<DrawingApprovalStatusModel> drawingApprovalItems =
      <DrawingApprovalStatusModel>[].obs;

  bool get hasData =>
      topMetrics.isNotEmpty ||
      productionOverviewItems.isNotEmpty ||
      recentShipperCards.isNotEmpty ||
      shipperFiles.isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<PlantSocketService>()) {
      final socketService = Get.find<PlantSocketService>();
      if (!socketService.isConnected.value) {
        socketService.connect();
      }
      _socketSubscription = socketService.listenFor(
        PlantSocketService.plantEvents,
        (_) => loadDashboardData(silent: true),
      );
    }
    final hasCache = _loadFromCache(selectedTimeFilter.value);
    loadDashboardData(silent: hasCache);
  }

  @override
  void onClose() {
    _socketSubscription?.cancel();
    super.onClose();
  }

  String _formatDate(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '—';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final months = [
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
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return '—';
    }
  }

  String _formatTime(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '$hour:$minute $period';
    } catch (_) {
      return '';
    }
  }

  String _text(dynamic value) => value == null || value.toString().isEmpty
      ? '—' : value.toString();

  String _quantity(dynamic value, String unit) => value == null
      ? '—' : '${value is num ? value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '') : value} $unit';

  List<Map<String, dynamic>> _rows(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value == null) return [];
    if (value is! List || value.any((row) => row is! Map)) {
      throw FormatException('Invalid dashboard $key response.');
    }
    return value.map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  String _cleanId(dynamic value) {
    if (value == null) return '';
    final str = value.toString().trim();
    return (str == '—' || str == '-') ? '' : str;
  }

  BadgeStatusType _badge(dynamic status) {
    switch (status) {
      case 'approved': return BadgeStatusType.approved;
      case 'rejected':
      case 'revision_sent': return BadgeStatusType.revisionSent;
      case 'order_sent': return BadgeStatusType.orderSent;
      case 'received': return BadgeStatusType.fileReceived;
      default: return BadgeStatusType.pending;
    }
  }

  void _clearData() {
    _lastDashboardData = null;
    _lastBomStats = null;
    _lastShipperStats = null;
    _lastDeliveriesStats = null;
    _lastProjectStats = null;
    _lastProjectsList = null;
    topMetrics.clear();
    productionOverviewItems.clear();
    shipperFiles.clear();
    plantAlerts.clear();
    freightCarriers.clear();
    recentShipperCards.clear();
    drawingApprovalItems.clear();
  }

  int _requestVersion = 0;
  Future<void> loadDashboardData({bool silent = false}) async {
    final version = ++_requestVersion;
    if (!silent && !hasData) isLoading.value = true;
    errorMessage.value = '';
    final currentFilter = selectedTimeFilter.value;
    AppLogger.info('[Dashboard:API] Fetching dashboard from backend (GET plant/dashboard?filter=$currentFilter)...');
    try {
      final dashboardFuture = repository.fetchDashboard(filter: currentFilter);
      final projectStatsFuture = repository
          .fetchProjectStats(filter: currentFilter)
          .catchError((_) => null);
      final projectsFuture = repository
          .fetchProjects(limit: 100, filter: currentFilter)
          .catchError((_) => null);
      final bomStatsFuture =
          repository.fetchBomStats(filter: currentFilter).catchError((_) => null);
      final shipperStatsFuture = repository
          .fetchShipperFilesStats(filter: currentFilter)
          .catchError((_) => null);
      final deliveriesStatsFuture = repository
          .fetchDeliveriesStats(filter: currentFilter)
          .catchError((_) => null);

      final data = await dashboardFuture;
      if (version != _requestVersion || isClosed) return;

      AppLogger.info(
        '[Dashboard:API] Received backend response for filter="$currentFilter":\n'
        '  - productionOverview: ${data['productionOverview']}\n'
        '  - productionOverviewToday: ${data['productionOverviewToday']}\n'
        '  - stats: ${data['stats']}',
      );

      // Fast-path: immediately apply primary dashboard response for instant UI updates
      _applyDashboardData(
        data: data,
        bomStats: _lastBomStats,
        shipperStats: _lastShipperStats,
        deliveriesStats: _lastDeliveriesStats,
        projectStats: _lastProjectStats,
        projectsList: _lastProjectsList,
        currentFilter: currentFilter,
      );
      isFilterLoading.value = false;

      final projectStats = await projectStatsFuture;
      final projectsResp = await projectsFuture;
      final bomStats = await bomStatsFuture;
      final shipperStats = await shipperStatsFuture;
      final deliveriesStats = await deliveriesStatsFuture;
      if (version != _requestVersion || isClosed) return;

      final List<Map<String, dynamic>>? projectsList =
          projectsResp != null && projectsResp['projects'] is List
              ? (projectsResp['projects'] as List)
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
              : null;

      _applyDashboardData(
        data: data,
        bomStats: bomStats,
        shipperStats: shipperStats,
        deliveriesStats: deliveriesStats,
        projectStats: projectStats,
        projectsList: projectsList,
        currentFilter: currentFilter,
      );

      _saveToCache(
        currentFilter,
        data: data,
        bomStats: bomStats,
        shipperStats: shipperStats,
        deliveriesStats: deliveriesStats,
        projectStats: projectStats,
        projectsList: projectsList,
      );
    } catch (error, stack) {
      if (version != _requestVersion || isClosed) return;
      AppLogger.error('[Dashboard:API] Failed to fetch dashboard data for filter="$currentFilter"', error, stack);
      if (!silent) {
        _clearData();
        errorMessage.value = error.toString();
      }
    } finally {
      if (version == _requestVersion && !isClosed) {
        isLoading.value = false;
        isFilterLoading.value = false;
      }
    }
  }

  void _saveToCache(
    String filter, {
    required Map<String, dynamic> data,
    Map<String, dynamic>? bomStats,
    Map<String, dynamic>? shipperStats,
    Map<String, dynamic>? deliveriesStats,
    Map<String, dynamic>? projectStats,
    List<Map<String, dynamic>>? projectsList,
  }) {
    if (!Get.isRegistered<SharedPrefService>()) return;
    try {
      final cacheMap = {
        'data': data,
        'bomStats': bomStats,
        'shipperStats': shipperStats,
        'deliveriesStats': deliveriesStats,
        'projectStats': projectStats,
        'projectsList': projectsList,
      };
      Get.find<SharedPrefService>()
          .setCachedDashboardData(filter, jsonEncode(cacheMap));
    } catch (_) {}
  }

  bool _loadFromCache(String filter) {
    if (!Get.isRegistered<SharedPrefService>()) return false;
    try {
      final cachedStr =
          Get.find<SharedPrefService>().getCachedDashboardData(filter);
      if (cachedStr == null || cachedStr.isEmpty) return false;
      final decoded = jsonDecode(cachedStr);
      if (decoded is! Map) return false;
      final data = decoded['data'];
      if (data is! Map || data['stats'] is! Map) return false;

      final dataMap = Map<String, dynamic>.from(data);
      final bomStats = decoded['bomStats'] is Map
          ? Map<String, dynamic>.from(decoded['bomStats'])
          : null;
      final shipperStats = decoded['shipperStats'] is Map
          ? Map<String, dynamic>.from(decoded['shipperStats'])
          : null;
      final deliveriesStats = decoded['deliveriesStats'] is Map
          ? Map<String, dynamic>.from(decoded['deliveriesStats'])
          : null;
      final projectStats = decoded['projectStats'] is Map
          ? Map<String, dynamic>.from(decoded['projectStats'])
          : null;
      final projectsList = decoded['projectsList'] is List
          ? (decoded['projectsList'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : null;

      _applyDashboardData(
        data: dataMap,
        bomStats: bomStats,
        shipperStats: shipperStats,
        deliveriesStats: deliveriesStats,
        projectStats: projectStats,
        projectsList: projectsList,
        currentFilter: filter,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> _extractProductionMetrics(
    Map<String, dynamic> data,
    String currentFilter,
  ) {
    final filterKey = currentFilter == 'today'
        ? 'productionOverviewToday'
        : (currentFilter == 'week'
            ? 'productionOverviewWeek'
            : 'productionOverviewMonth');

    Map<String, dynamic>? result;

    // 1. Primary backend key for the dynamic filtered range (GET /api/plant/dashboard?filter=...)
    if (data['productionOverview'] is Map &&
        (data['productionOverview'] as Map).isNotEmpty) {
      final po = data['productionOverview'] as Map;
      final poFilter = (po['filter'] ?? '').toString().toLowerCase();
      if (poFilter.isEmpty || poFilter == currentFilter.toLowerCase()) {
        result = Map<String, dynamic>.from(po);
      }
    }
    if (result == null &&
        data['production_overview'] is Map &&
        (data['production_overview'] as Map).isNotEmpty) {
      result = Map<String, dynamic>.from(data['production_overview'] as Map);
    }

    // 2. Specific filter keys (productionOverviewMonth, productionOverviewWeek, productionOverviewToday)
    if (result == null && data[filterKey] is Map && (data[filterKey] as Map).isNotEmpty) {
      result = Map<String, dynamic>.from(data[filterKey] as Map);
    }
    final capitalizeKey = 'productionOverview${currentFilter.capitalizeFirst}';
    if (result == null && data[capitalizeKey] is Map && (data[capitalizeKey] as Map).isNotEmpty) {
      result = Map<String, dynamic>.from(data[capitalizeKey] as Map);
    }

    // 3. Backward compatibility for 'today'
    if (result == null && currentFilter == 'today') {
      if (data['productionOverviewToday'] is Map &&
          (data['productionOverviewToday'] as Map).isNotEmpty) {
        result = Map<String, dynamic>.from(data['productionOverviewToday'] as Map);
      } else if (data['production_overview_today'] is Map &&
          (data['production_overview_today'] as Map).isNotEmpty) {
        result = Map<String, dynamic>.from(data['production_overview_today'] as Map);
      }
    }

    // 4. Fallback checks in stats object
    if (result == null) {
      final stats = data['stats'] is Map ? (data['stats'] as Map) : null;
      if (stats?['productionOverview'] is Map &&
          (stats!['productionOverview'] as Map).isNotEmpty) {
        result = Map<String, dynamic>.from(stats['productionOverview'] as Map);
      } else if (stats?[filterKey] is Map && (stats![filterKey] as Map).isNotEmpty) {
        result = Map<String, dynamic>.from(stats[filterKey] as Map);
      } else if (currentFilter == 'today' &&
          stats?['productionOverviewToday'] is Map &&
          (stats!['productionOverviewToday'] as Map).isNotEmpty) {
        result = Map<String, dynamic>.from(stats['productionOverviewToday'] as Map);
      }
    }

    // 5. If map exists even with null/empty values, preserve it
    result ??= data['productionOverview'] is Map
        ? Map<String, dynamic>.from(data['productionOverview'] as Map)
        : (data[filterKey] is Map
            ? Map<String, dynamic>.from(data[filterKey] as Map)
            : (data['productionOverviewToday'] is Map
                ? Map<String, dynamic>.from(data['productionOverviewToday'] as Map)
                : <String, dynamic>{}));

    AppLogger.info(
      '[Dashboard:ProductionOverview] Resolved metrics for filter="$currentFilter":\n'
      '  plannedTonnage: ${result['plannedTonnage']},\n'
      '  producedTonnage: ${result['producedTonnage']},\n'
      '  utilizationPct: ${result['utilizationPct']},\n'
      '  onTimeDeliveryPct: ${result['onTimeDeliveryPct']},\n'
      '  reworkRejectionPct: ${result['reworkRejectionPct']}',
    );

    return result;
  }

  void _applyDashboardData({
    required Map<String, dynamic> data,
    Map<String, dynamic>? bomStats,
    Map<String, dynamic>? shipperStats,
    Map<String, dynamic>? deliveriesStats,
    Map<String, dynamic>? projectStats,
    List<Map<String, dynamic>>? projectsList,
    required String currentFilter,
  }) {
    final stats = data['stats'];
    if (stats is! Map) throw const FormatException('Invalid dashboard statistics.');

    _lastDashboardData = data;
    _lastBomStats = bomStats;
    _lastShipperStats = shipperStats;
    _lastDeliveriesStats = deliveriesStats;
    _lastProjectStats = projectStats;
    _lastProjectsList = projectsList;

    final mergedDeliveriesStats =
        deliveriesStats ?? (data['deliveriesStats'] as Map<String, dynamic>?);

    final production = _extractProductionMetrics(data, currentFilter);

    final files = _rows(data, 'recentShipperFiles');
    final alerts = _rows(data, 'plantAlerts');
    final carriers = _rows(data, 'freightCarriers');
    final drawings = _rows(data, 'drawingApprovalStatus');

    // Cross-validate status counts from live projects list
    int computedInProd = 0;
    int computedReady = 0;
    int computedDispatched = 0;
    int computedPending = 0;

    if (projectsList != null && projectsList.isNotEmpty) {
      for (final p in projectsList) {
        final lifecycle = (p['lifecycleStatus'] ?? '').toString().toLowerCase();
        final status = (p['status'] ?? '').toString().toLowerCase();
        final drawing = (p['drawingStatus'] ?? '').toString().toLowerCase();

        // In Production
        if (lifecycle == 'production_planning' ||
            lifecycle == 'fabrication_started' ||
            lifecycle == 'quality_inspection' ||
            lifecycle == 'packing_bundling' ||
            lifecycle == 'in_production' ||
            status == 'in_production' ||
            status == 'in production') {
          computedInProd++;
        }

        // Ready to Dispatch
        if (lifecycle == 'shipper_prepared' ||
            lifecycle == 'ready_for_delivery' ||
            lifecycle == 'ready_for_dispatch' ||
            lifecycle == 'ready_to_dispatch' ||
            status == 'ready_for_delivery') {
          computedReady++;
        }

        // Dispatched
        if (lifecycle == 'dispatched' ||
            lifecycle == 'delivered' ||
            status == 'dispatched') {
          computedDispatched++;
        }

        // Pending Approval
        if (drawing == 'pending' ||
            drawing == 'pending_approval' ||
            drawing == 'revision_sent' ||
            drawing == 'pending_review' ||
            lifecycle == 'released_to_plant' ||
            lifecycle == 'drawings_received' ||
            lifecycle == 'pending_approval' ||
            lifecycle == 'pending_customer_approval' ||
            status == 'pending_approval') {
          computedPending++;
        }
      }
    }

    String resolveMetricCount(dynamic primary, dynamic secondary, int computed) {
      if (primary != null && primary.toString().isNotEmpty) {
        final parsed = int.tryParse(primary.toString());
        if (parsed != null && parsed == 0 && computed > 0) {
          return computed.toString();
        }
        return primary.toString();
      }
      if (secondary != null && secondary.toString().isNotEmpty) {
        final parsed = int.tryParse(secondary.toString());
        if (parsed != null && parsed == 0 && computed > 0) {
          return computed.toString();
        }
        return secondary.toString();
      }
      if (computed > 0) return computed.toString();
      return primary != null ? primary.toString() : '0';
    }

    final totalProjectsVal = stats['totalProjects'] ??
        stats['total'] ??
        stats['total_projects'] ??
        projectStats?['totalProjects'] ??
        (projectsList != null && projectsList.isNotEmpty
            ? projectsList.length
            : null);

    final inProductionCount = resolveMetricCount(
      stats['inProduction'] ?? stats['projectsInProduction'] ?? stats['in_production'] ?? stats['production'],
      projectStats?['inProduction'] ?? projectStats?['activeProjects'],
      computedInProd,
    );

    final readyToDispatchCount = resolveMetricCount(
      stats['readyToDispatch'] ?? stats['readyForDispatch'] ?? stats['ready_to_dispatch'] ?? stats['ready_for_dispatch'] ?? stats['ready'],
      projectStats?['readyToDispatch'] ?? projectStats?['readyForDispatch'],
      computedReady,
    );

    final dispatchedTodayCount = resolveMetricCount(
      stats['dispatchedToday'] ?? stats['dispatched_today'] ?? stats['dispatched'] ?? stats['todayDispatched'],
      deliveriesStats?['dispatchedToday'] ?? projectStats?['dispatchedToday'],
      computedDispatched,
    );

    final pendingApprovalCount = resolveMetricCount(
      stats['pendingApproval'] ?? stats['pendingCustomerApproval'] ?? stats['pending_approval'] ?? stats['pending'],
      projectStats?['pendingCustomerApproval'] ?? projectStats?['pendingApproval'],
      computedPending,
    );

    topMetrics.assignAll([
      TopMetricModel(
        title: 'Total Projects',
        count: _text(totalProjectsVal),
        iconAsset: AppIcons.totalProject,
        backgroundColor: AppColors.totalProjectsCard,
      ),
      TopMetricModel(
        title: 'In Production',
        count: inProductionCount,
        iconAsset: AppIcons.inProduction,
        backgroundColor: AppColors.inProductionCard,
      ),
      TopMetricModel(
        title: 'Ready to Dispatch',
        count: readyToDispatchCount,
        iconAsset: AppIcons.readyToDispatch,
        backgroundColor: AppColors.readyToDispatchCard,
      ),
      TopMetricModel(
        title: 'Dispatched Today',
        count: dispatchedTodayCount,
        iconAsset: AppIcons.dispatchedToday,
        backgroundColor: AppColors.dispatchedTodayCard,
      ),
      TopMetricModel(
        title: 'Pending Approval',
        count: pendingApprovalCount,
        iconAsset: AppIcons.pendingApproval,
        backgroundColor: AppColors.pendingApprovalCard,
      ),
    ]);

    productionOverviewItems.assignAll([
      ProductionOverviewModel(
        iconAsset: AppIcons.plannedTonnage,
        label: 'Planned Tonnage',
        value: _quantity(
          production['plannedTonnage'] ??
              production['planned_tonnage'] ??
              production['planned'],
          'MT',
        ),
      ),
      ProductionOverviewModel(
        iconAsset: AppIcons.producedTonnage,
        label: 'Produced Tonnage',
        value: _quantity(
          production['producedTonnage'] ??
              production['produced_tonnage'] ??
              production['produced'],
          'MT',
        ),
      ),
      ProductionOverviewModel(
        iconAsset: AppIcons.utilization,
        label: 'Utilization',
        value: _quantity(
          production['utilizationPct'] ??
              production['utilization_pct'] ??
              production['utilization'],
          '%',
        ),
      ),
      ProductionOverviewModel(
        iconAsset: AppIcons.onTimeDelivery,
        label: 'On-Time Delivery',
        value: _quantity(
          production['onTimeDeliveryPct'] ??
              production['on_time_delivery_pct'] ??
              production['onTimeDelivery'],
          '%',
        ),
      ),
      ProductionOverviewModel(
        iconAsset: AppIcons.rework,
        label: 'Rework/Rejection',
        value: _quantity(
          production['reworkRejectionPct'] ??
              production['rework_rejection_pct'] ??
              production['reworkRejection'],
          '%',
        ),
      ),
    ]);

    final fileByFileName = <String, Map<String, dynamic>>{};
    final fileByProjectName = <String, Map<String, dynamic>>{};
    for (final f in files) {
      final fName = (f['fileName'] ?? '').toString().trim().toLowerCase();
      if (fName.isNotEmpty) {
        fileByFileName[fName] = f;
      }
      final pName = (f['projectName'] ?? '').toString().trim().toLowerCase();
      if (pName.isNotEmpty) {
        fileByProjectName[pName] = f;
      }
    }

    recentShipperCards.assignAll(files.map((row) => RecentShipperFileCardModel(
      requestId: _cleanId(row['requestId'] ?? row['_id'] ?? row['id']),
      projectCode: _text(row['projectId']),
      title: _text(row['projectName']),
      site: _text(row['vendorName']),
      fileName: _text(row['fileName']),
      uploadDate: _formatDate(row['uploadDate']?.toString()),
      items: _text(row['items']),
      rates: row['rate'] == null ? '—' : '\$${row['rate']}',
      weight: _quantity(row['weight'], 'lbs'),
      status: _text(row['status']).replaceAll('_', ' '),
      statusType: _badge(row['status']),
    )));

    shipperFiles.assignAll(files.map((row) => ShipperFileReceivedModel(
      title: _text(row['projectName']),
      subtitle: _text(row['fileName']),
      itemCount: _text(row['items']),
      date: _formatDate(row['uploadDate']?.toString()),
      time: _formatTime(row['uploadDate']?.toString()),
      iconAsset: AppIcons.pdf,
      iconBgColor: AppColors.badgeBlueBg,
      iconColor: AppColors.badgeBlueText,
    )));
    plantAlerts.assignAll(alerts.map((row) => PlantAlertModel(
      title: _text(row['message']),
      timeText: _formatTime(row['occurredAt']?.toString()),
      iconAsset: AppIcons.file,
      iconBgColor: AppColors.badgeBlueBg,
      iconColor: AppColors.badgeBlueText,
    )));
    if (carriers.isNotEmpty) {
      freightCarriers.assignAll(carriers.map((row) => FreightCarrierModel(
        title: _text(row['carrierName']),
        loadsCount: '${_text(row['loadsToday'])} Loads Today',
        status: _text(row['status']),
        isOnTime: row['status'] == 'On Time',
        iconAsset: AppIcons.truckDelivery,
      )));
    } else if (mergedDeliveriesStats != null &&
        (mergedDeliveriesStats['totalCount'] != null ||
            mergedDeliveriesStats['scheduledCount'] != null)) {
      final totalLoads = mergedDeliveriesStats['totalCount'] ?? 0;
      final scheduledLoads = mergedDeliveriesStats['scheduledCount'] ?? 0;
      final inTransitLoads = mergedDeliveriesStats['inTransitCount'] ?? 0;
      final deliveredLoads = mergedDeliveriesStats['deliveredCount'] ?? 0;
      freightCarriers.assignAll([
        FreightCarrierModel(
          title: 'Active Freight Shipments',
          loadsCount: '$totalLoads Total Loads',
          status: inTransitLoads > 0 ? 'In Transit ($inTransitLoads)' : 'Active',
          isOnTime: true,
          iconAsset: AppIcons.roadkingLogistics,
        ),
        FreightCarrierModel(
          title: 'Scheduled Dispatches',
          loadsCount: '$scheduledLoads Scheduled',
          status: 'Scheduled',
          isOnTime: true,
          iconAsset: AppIcons.swiftTransport,
        ),
        FreightCarrierModel(
          title: 'Delivered Orders',
          loadsCount: '$deliveredLoads Delivered',
          status: 'Delivered',
          isOnTime: true,
          iconAsset: AppIcons.globalFreightLines,
        ),
      ]);
    } else {
      freightCarriers.clear();
    }
    drawingApprovalItems.assignAll(drawings.map((row) {
      final client = _text(row['client']);
      final projName = _text(row['projectName']);
      final fName = _text(row['fileName']);
      final statusVal = _text(row['status']);

      final match = fileByFileName[fName.toLowerCase()] ??
          fileByProjectName[projName.toLowerCase()] ??
          fileByProjectName[client.toLowerCase()];

      final reqId = _cleanId(
          row['requestId'] ?? match?['requestId'] ?? match?['_id'] ?? match?['id']);
      final projId = _cleanId(row['projectId'] ?? match?['projectId']);
      final bId = _cleanId(row['buildingId']);

      return DrawingApprovalStatusModel(
        clientName: client,
        projectName: projName,
        fileName: fName,
        sentDate: _formatDate(row['sentDate']?.toString()),
        status: statusVal.replaceAll('_', ' '),
        statusType: _badge(row['status']),
        avatarInitial: client.isNotEmpty && client != '—'
            ? client.substring(0, 1).toUpperCase()
            : 'P',
        requestId: reqId,
        projectId: projId,
        buildingId: bId,
      );
    }));
  }

  Future<void> openShipperFileDetails({
    String? requestId,
    String? projectName,
    String? clientName,
    String? projectId,
    String? buildingId,
    String? fileName,
  }) async {
    String directId = (requestId ?? '').trim();
    final pName = (projectName ?? '').trim().toLowerCase();
    final cName = (clientName ?? '').trim().toLowerCase();
    final pCode = (projectId ?? '').trim().toLowerCase();
    final fName = (fileName ?? '').trim().toLowerCase();

    if (directId.isEmpty) {

      for (final card in recentShipperCards) {
        if (card.requestId.trim().isEmpty) continue;
        if (fName.isNotEmpty && card.fileName.trim().toLowerCase() == fName) {
          directId = card.requestId.trim();
          break;
        }
        if (pCode.isNotEmpty && card.projectCode.trim().toLowerCase() == pCode) {
          directId = card.requestId.trim();
          break;
        }
        if (pName.isNotEmpty && card.title.trim().toLowerCase() == pName) {
          directId = card.requestId.trim();
          break;
        }
        if (cName.isNotEmpty && card.site.trim().toLowerCase() == cName) {
          directId = card.requestId.trim();
          break;
        }
      }
    }

    if (directId.isEmpty) {
      try {
        final projects = await repository.fetchShipperProjects();
        Map<String, dynamic>? matchedProject;
        for (final p in projects) {
          final projName = (p['projectName'] ?? '').toString().trim().toLowerCase();
          final custName = (p['customerName'] ?? '').toString().trim().toLowerCase();
          final projCode = (p['projectId'] ?? p['jobId'] ?? '').toString().trim().toLowerCase();

          if (pCode.isNotEmpty && projCode == pCode) {
            matchedProject = p;
            break;
          }
          if (pName.isNotEmpty &&
              (projName == pName || projName.contains(pName) || pName.contains(projName))) {
            matchedProject = p;
            break;
          }
          if (cName.isNotEmpty &&
              (custName == cName || custName.contains(cName) || cName.contains(custName))) {
            matchedProject = p;
            break;
          }
        }

        if (matchedProject != null) {
          final leadId = (matchedProject['leadId'] ?? '').toString().trim();
          if (leadId.isNotEmpty) {
            final requests = await repository.fetchProjectShipperRequests(leadId);
            if (requests.isNotEmpty) {
              directId = (requests.first['requestId'] ?? requests.first['_id'] ?? '').toString().trim();
            }
          }
        }
      } catch (_) {}
    }

    if (directId.isNotEmpty) {
      if (Get.isRegistered<SharedPrefService>()) {
        Get.find<SharedPrefService>().setLastShipperRequestId(directId);
      }
      Get.toNamed(
        AppRoutes.shipperFileDetails,
        parameters: {'id': directId},
      );
      return;
    }

    Get.toNamed(AppRoutes.shipperFiles);
  }
}
