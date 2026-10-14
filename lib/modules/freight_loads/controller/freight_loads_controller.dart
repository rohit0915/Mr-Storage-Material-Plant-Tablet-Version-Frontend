import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/services/file_export_service.dart';
import '../../../app/services/plant_socket_service.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../../awarded_loads/widgets/freight_filter_dialog.dart';
import '../model/freight_loads_model.dart';
import '../repository/delivery_repository.dart';
import '../widgets/award_load_dialog.dart';
import '../widgets/request_revision_dialog.dart';

class FreightLoadsController extends GetxController {
  final DeliveryRepository repository;
  FreightLoadsController({required this.repository});

  final RxBool isLoading = true.obs;
  final RxBool isDetailsLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxList<FreightLoadSummaryStatModel> summaryStats =
      <FreightLoadSummaryStatModel>[].obs;
  final RxList<FreightLoadItemModel> freightLoadsList =
      <FreightLoadItemModel>[].obs;
  final Rx<FreightLoadItemModel?> detailLoadItem = Rx<FreightLoadItemModel?>(
    null,
  );
  final RxList<CarrierBidModel> carrierBidsList = <CarrierBidModel>[].obs;
  final Rx<Map<String, dynamic>> bidsStats = Rx<Map<String, dynamic>>({});
  final Rx<Map<String, dynamic>> bidRange = Rx<Map<String, dynamic>>({});
  final RxInt selectedDetailsTabIndex = 0.obs;
  final RxString selectedLoadId = ''.obs;
  final RxString searchQuery = ''.obs;
  final RxBool isTableLoading = false.obs;
  final RxString selectedStatus = ''.obs;
  final RxInt currentPage = 1.obs;
  final RxInt totalResults = 0.obs;
  static const int pageSize = 20;
  final RxString bidSortBy = 'Low to High'.obs;
  final RxString bidFilterStatus = 'All Bids'.obs;
  Worker? _searchWorker;
  StreamSubscription<PlantSocketEvent>? _socketSubscription;

  @override
  void onInit() {
    super.onInit();
    selectedLoadId.value = Get.parameters['id'] ?? '';
    _searchWorker = debounce<String>(searchQuery, (_) {
      currentPage.value = 1;
      loadData(isSearchOrFilter: true);
    }, time: const Duration(milliseconds: 500));
    if (Get.isRegistered<PlantSocketService>()) {
      _socketSubscription = Get.find<PlantSocketService>().listenFor(
        {'freight_bid_submitted', 'all_freight_bids_submitted'},
        (_) {
          loadData();
          if (selectedLoadId.value.isNotEmpty) {
            loadCarrierBidsData(selectedLoadId.value);
          }
        },
      );
    }
    loadData();
    if (selectedLoadId.value.isNotEmpty) {
      initDetails(selectedLoadId.value);
    }
  }

  void initDetails(String id) {
    if (id.isEmpty) return;
    selectedLoadId.value = id;
    selectedDetailsTabIndex.value = 0;
    detailLoadItem.value = null;
    bidSortBy.value = 'Low to High';
    bidFilterStatus.value = 'All Bids';
    carrierBidsList.clear();
    loadCarrierBidsData(id);
  }

  void setBidSort(String sort) {
    bidSortBy.value = sort;
  }

  void setBidFilter(String filter) {
    bidFilterStatus.value = filter;
  }

  List<CarrierBidModel> get filteredCarrierBids {
    List<CarrierBidModel> list = List<CarrierBidModel>.from(carrierBidsList);

    // 1. Status Filter
    final filter = bidFilterStatus.value;
    if (filter == 'Awarded') {
      list = list.where((b) {
        final st = b.status.toLowerCase();
        return b.isAwarded || st == 'awarded' || st == 'selected';
      }).toList();
    } else if (filter == 'Submitted' || filter == 'Active Bids') {
      list = list.where((b) {
        final st = b.status.toLowerCase();
        final amt = b.bidAmount.toLowerCase();
        final isPending =
            amt == 'pending' ||
            amt == '-' ||
            amt == '—' ||
            st == 'pending' ||
            st == 'invited' ||
            st == 'bidding_sent';
        return !isPending;
      }).toList();
    } else if (filter == 'Pending') {
      list = list.where((b) {
        final st = b.status.toLowerCase();
        final amt = b.bidAmount.toLowerCase();
        final isPending =
            amt == 'pending' ||
            amt == '-' ||
            amt == '—' ||
            st == 'pending' ||
            st == 'invited' ||
            st == 'bidding_sent';
        return isPending;
      }).toList();
    }

    // 2. Sorting
    final sort = bidSortBy.value;
    list.sort((a, b) {
      final cleanA = a.bidAmount.replaceAll(RegExp(r'[^0-9.]'), '');
      final cleanB = b.bidAmount.replaceAll(RegExp(r'[^0-9.]'), '');
      final valA = double.tryParse(cleanA);
      final valB = double.tryParse(cleanB);
      final hasAmtA = valA != null && valA > 0;
      final hasAmtB = valB != null && valB > 0;

      switch (sort) {
        case 'Low to High':
          if (hasAmtA && hasAmtB) return valA.compareTo(valB);
          if (hasAmtA) return -1;
          if (hasAmtB) return 1;
          return a.carrierName.compareTo(b.carrierName);

        case 'High to Low':
          if (hasAmtA && hasAmtB) return valB.compareTo(valA);
          if (hasAmtA) return -1;
          if (hasAmtB) return 1;
          return a.carrierName.compareTo(b.carrierName);

        case 'Highest Rating':
          final ratingComp = b.rating.compareTo(a.rating);
          if (ratingComp != 0) return ratingComp;
          if (hasAmtA && hasAmtB) return valA.compareTo(valB);
          return 0;

        case 'Fastest Delivery':
          final matchA = RegExp(r'\d+').firstMatch(a.deliveryDays);
          final matchB = RegExp(r'\d+').firstMatch(b.deliveryDays);
          final daysA = matchA != null
              ? int.tryParse(matchA.group(0)!) ?? 9999
              : 9999;
          final daysB = matchB != null
              ? int.tryParse(matchB.group(0)!) ?? 9999
              : 9999;
          if (daysA != daysB) return daysA.compareTo(daysB);
          if (hasAmtA && hasAmtB) return valA.compareTo(valB);
          return 0;

        case 'Most Recent':
          final dA = _parseBidDate(a.submittedDate);
          final dB = _parseBidDate(b.submittedDate);
          if (dA != null && dB != null) return dB.compareTo(dA);
          if (dA != null) return -1;
          if (dB != null) return 1;
          return b.submittedDate.compareTo(a.submittedDate);

        default:
          return 0;
      }
    });

    return list;
  }

  DateTime? _parseBidDate(String dateStr) {
    if (dateStr.isEmpty || dateStr.toLowerCase() == 'pending') return null;
    try {
      final parts = dateStr.split('/');
      if (parts.length == 3) {
        final p0 = int.tryParse(parts[0]) ?? 1;
        final p1 = int.tryParse(parts[1]) ?? 1;
        final p2 = int.tryParse(parts[2]) ?? 2026;
        return DateTime(p2, p1, p0);
      }
      return DateTime.tryParse(dateStr);
    } catch (_) {
      return null;
    }
  }

  @override
  void onClose() {
    _searchWorker?.dispose();
    _socketSubscription?.cancel();
    super.onClose();
  }

  Future<void> loadData({bool isSearchOrFilter = false}) async {
    if (isSearchOrFilter || freightLoadsList.isNotEmpty) {
      isTableLoading.value = true;
    } else {
      isLoading.value = true;
    }
    errorMessage.value = '';
    try {
      final results = await Future.wait([
        repository.freightStats(),
        repository.freightLoads(
          page: currentPage.value,
          limit: pageSize,
          search: searchQuery.value,
          status: selectedStatus.value,
        ),
      ]);
      _mapStats(results[0]);
      _mapLoads(results[1]);
    } catch (error) {
      errorMessage.value = error.toString();
      summaryStats.clear();
      freightLoadsList.clear();
    } finally {
      isLoading.value = false;
      isTableLoading.value = false;
    }
  }

  void showFilterDialog() => Get.dialog(
    FreightFilterDialog(
      initialStatus: selectedStatus.value.isEmpty ? null : selectedStatus.value,
      statuses: freightLoadsList.map((item) => item.status).toSet().toList(),
      projects: freightLoadsList.map((item) => item.project).toSet().toList(),
      onApplyStatus: (status) {
        selectedStatus.value = status ?? '';
        currentPage.value = 1;
        loadData();
      },
    ),
  );

  Future<void> exportLoads() async {
    try {
      await FileExportService.saveCsv(
        fileName: 'freight_loads',
        rows: [
          const [
            'Request ID',
            'Project',
            'Description',
            'From',
            'To',
            'Pickup Date',
            'Delivery Date',
            'Bids',
            'Status',
          ],
          ...filteredFreightLoads.map(
            (item) => [
              item.requestId,
              item.project,
              item.description,
              item.routeFrom,
              item.routeTo,
              item.pickupDate,
              item.deliveryDate,
              item.bids,
              item.status,
            ],
          ),
        ],
      );
      CommonSnackbar.showSuccess(
        title: 'Export complete',
        message: 'freight_loads.csv was downloaded.',
      );
    } catch (error) {
      CommonSnackbar.showError(
        title: 'Export failed',
        message: error.toString(),
      );
    }
  }

  Future<void> exportCarrierBids() async {
    try {
      await FileExportService.saveCsv(
        fileName:
            'freight_request_${selectedLoadId.value.isEmpty ? 'export' : selectedLoadId.value}',
        rows: [
          const [
            'Carrier',
            'Rating',
            'Bid Amount',
            'Delivery Days',
            'Best Rate',
          ],
          ...carrierBidsList.map(
            (item) => [
              item.carrierName,
              item.rating,
              item.bidAmount,
              item.deliveryDays,
              item.isBestRate ? 'Yes' : 'No',
            ],
          ),
        ],
      );
      CommonSnackbar.showSuccess(
        title: 'Export complete',
        message: 'Freight request CSV was downloaded.',
      );
    } catch (error) {
      CommonSnackbar.showError(
        title: 'Export failed',
        message: error.toString(),
      );
    }
  }

  void _mapStats(Map<String, dynamic> stats) {
    summaryStats.assignAll([
      _stat(
        'Total Loads',
        stats['totalLoads'] ?? stats['total'],
        const Color(0xFF22C55E),
        Icons.local_shipping_outlined,
      ),
      _stat(
        'In Transit',
        stats['inTransit'],
        const Color(0xFFF97316),
        Icons.local_shipping_outlined,
      ),
      _stat(
        'Delivered',
        stats['delivered'],
        const Color(0xFF22C55E),
        Icons.check_circle_outline,
      ),
      _stat(
        'Total Spent',
        _money(stats['totalSpent']),
        const Color(0xFF2563EB),
        Icons.attach_money,
      ),
      _stat(
        'Requested Loads',
        stats['requestedLoads'] ?? stats['requested'] ?? stats['total'],
        const Color(0xFFEC4899),
        Icons.local_shipping_outlined,
      ),
      _stat(
        'Bids Pending',
        stats['bidsPending'] ?? stats['pending'],
        const Color(0xFF3B82F6),
        Icons.info_outline,
      ),
    ]);
  }

  FreightLoadSummaryStatModel _stat(
    String label,
    dynamic value,
    Color color,
    IconData icon,
  ) => FreightLoadSummaryStatModel(
    label: label,
    value: value?.toString() ?? '0',
    themeColor: color,
    icon: icon,
  );

  void _mapLoads(Map<String, dynamic> data) {
    final raw = data['requests'] is List
        ? data['requests'] as List
        : data['deliveries'] is List
        ? data['deliveries'] as List
        : data['data'] is List
        ? data['data'] as List
        : const [];
    totalResults.value = _integer(data['total'], fallback: raw.length);
    freightLoadsList.assignAll(
      raw.whereType<Map>().map((entry) {
        final item = Map<String, dynamic>.from(entry);
        final project = _map(item['project'] ?? item['lead']);
        final route = _map(item['route']);
        final loadSize = _map(item['loadSize']);
        final poc = _map(item['receivingPoc'] ?? item['poc']);

        return FreightLoadItemModel(
          id: _text(item['_id'] ?? item['id']),
          requestId: _text(
            item['deliveryNumber'] ?? item['requestId'] ?? item['_id'],
          ),
          requestedDate: _date(item['requestedAt'] ?? item['createdAt']),
          project: _text(
            item['projectName'] ?? project['projectName'] ?? project['name'],
          ),
          description: _text(item['description'] ?? item['itemDescription']),
          routeFrom: _text(
            item['pickupLocation'] ?? route['from'] ?? route['pickupLocation'],
          ),
          routeTo: _text(
            item['deliveryLocation'] ??
                item['siteLocation'] ??
                route['to'] ??
                route['deliveryLocation'],
          ),
          pickupDate: _date(item['pickupDate']),
          deliveryDate: _date(item['deliveryDate']),
          bids: item['awardedBidAmount'] == null
              ? item['bidCount'] == null
                    ? '-'
                    : '${item['bidCount']}'
              : _money(item['awardedBidAmount']),
          status: _status(item['status']),
          loadWeight: loadSize['weight'] == null && item['weight'] == null
              ? '-'
              : '${_number(loadSize['weight'] ?? item['weight'])} lbs',
          packageCount:
              loadSize['packageCount'] == null && item['packageCount'] == null
              ? ''
              : '${loadSize['packageCount'] ?? item['packageCount']} packages',
          dimensions: _formatDimensions(
            loadSize['dimensions'] ?? item['dimensions'],
          ),
          distance: _text(route['distance'] ?? item['distance']),
          materialType: _formatListOrString(
            item['materialType'] ?? item['material'],
          ),
          equipment: _formatListOrString(
            item['equipment'] ?? item['loadingEquipment'],
          ),
          receivingPocName: _text(
            poc['name'] ?? item['pocName'] ?? item['receivingPocName'],
          ),
          receivingPocPhone: _text(
            poc['phone'] ?? item['pocPhone'] ?? item['receivingPocPhone'],
          ),
          specialRequirements: _text(
            item['specialRequirements'] ?? item['requirements'],
          ),
          additionalNotes: _text(item['additionalNotes'] ?? item['notes']),
        );
      }),
    );
  }

  FreightLoadItemModel? get selectedLoadItem {
    if (detailLoadItem.value != null) return detailLoadItem.value;
    if (selectedLoadId.value.isEmpty) return null;
    return freightLoadsList.firstWhereOrNull(
      (item) =>
          item.id == selectedLoadId.value ||
          item.requestId == selectedLoadId.value,
    );
  }

  bool get hasPreviousPage => currentPage.value > 1;
  bool get hasNextPage => currentPage.value * pageSize < totalResults.value;

  Future<void> previousPage() async {
    if (!hasPreviousPage) return;
    currentPage.value--;
    await loadData();
  }

  Future<void> nextPage() async {
    if (!hasNextPage) return;
    currentPage.value++;
    await loadData();
  }

  List<FreightLoadItemModel> get filteredFreightLoads {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return freightLoadsList;
    return freightLoadsList
        .where(
          (item) =>
              item.requestId.toLowerCase().contains(query) ||
              item.project.toLowerCase().contains(query) ||
              item.description.toLowerCase().contains(query) ||
              item.status.toLowerCase().contains(query),
        )
        .toList();
  }

  void openFreightRequestDetails(FreightLoadItemModel item) {
    final id = item.id.isNotEmpty ? item.id : item.requestId;
    initDetails(id);
    Get.toNamed(AppRoutes.freightRequestDetails, parameters: {'id': id});
  }

  Future<void> loadCarrierBidsData(String deliveryId) async {
    if (deliveryId.isEmpty) return;
    isDetailsLoading.value = true;
    try {
      final results = await Future.wait([
        repository.bids(deliveryId).catchError((_) => <String, dynamic>{}),
        repository
            .freightDetail(deliveryId)
            .catchError((_) => <String, dynamic>{}),
      ]);
      final bidsData = results[0];
      final detailData = results[1];

      if (bidsData['stats'] is Map) {
        bidsStats.value = Map<String, dynamic>.from(bidsData['stats']);
      } else {
        bidsStats.value = {};
      }
      if (bidsData['bidRange'] is Map) {
        bidRange.value = Map<String, dynamic>.from(bidsData['bidRange']);
      } else {
        bidRange.value = {};
      }

      final rawBids = bidsData['bids'] is List
          ? bidsData['bids'] as List
          : const [];
      carrierBidsList.assignAll(
        rawBids.whereType<Map>().map((entry) {
          final item = Map<String, dynamic>.from(entry);
          final carrier = _map(item['carrier']);
          final ratingValue = item['rating'] is num
              ? item['rating'] as num
              : num.tryParse('${item['rating']}') ?? 0;
          final statusVal = _text(item['status'] ?? item['bidStatus'] ?? '');

          final amountRaw = item['amount'] ?? item['bidAmount'];
          final parsedAmount = amountRaw is num
              ? amountRaw
              : (amountRaw != null
                    ? num.tryParse(
                        '$amountRaw'.replaceAll(RegExp(r'[^0-9.]'), ''),
                      )
                    : null);
          final bool hasValidAmount = parsedAmount != null && parsedAmount > 0;
          final bool isPending =
              !hasValidAmount ||
              statusVal.toLowerCase() == 'pending' ||
              statusVal.toLowerCase() == 'invited' ||
              statusVal.toLowerCase() == 'bidding_sent';

          final isAwardedVal =
              hasValidAmount &&
              (statusVal.toLowerCase() == 'selected' ||
                  statusVal.toLowerCase() == 'awarded' ||
                  item['isSelected'] == true ||
                  item['isAwarded'] == true);

          final submittedRaw =
              item['submittedAt'] ?? item['createdAt'] ?? item['submittedDate'];
          final subDate =
              (hasValidAmount &&
                  submittedRaw != null &&
                  submittedRaw.toString().trim().isNotEmpty)
              ? _formatSubmittedDate(submittedRaw)
              : 'Pending';

          final notesRaw = _text(
            item['carrierNote'] ?? item['notes'] ?? item['carrierNotes'],
          );
          final notesVal = (notesRaw == '-' || notesRaw == '—') ? '' : notesRaw;

          final transitRaw = _text(item['deliveryDays'] ?? item['transitTime']);
          final transitVal = (transitRaw == '-' || transitRaw == '—')
              ? ''
              : transitRaw;

          final bidAmt = hasValidAmount ? _money(parsedAmount) : 'Pending';

          return CarrierBidModel(
            id: _text(item['_id'] ?? item['id'] ?? item['bidId']),
            carrierName: _text(
              item['carrierName'] ?? carrier['companyName'] ?? carrier['name'],
            ),
            rating: ratingValue.toDouble(),
            bidAmount: bidAmt,
            isBestRate:
                hasValidAmount &&
                (item['isLowest'] == true || item['isBestRate'] == true),
            deliveryDays: transitVal,
            status: isPending ? 'Pending' : statusVal,
            isAwarded: isAwardedVal,
            submittedDate: subDate,
            carrierNotes: notesVal,
            canRequestResubmit:
                hasValidAmount && item['canRequestResubmit'] != false,
            resubmitRequestedAt: item['resubmitRequestedAt']?.toString(),
            resubmitNote:
                item['plantNote']?.toString() ??
                item['resubmitNote']?.toString(),
            resubmitCount: item['resubmitCount'] is int
                ? item['resubmitCount'] as int
                : int.tryParse('${item['resubmitCount']}') ?? 0,
          );
        }),
      );

      if (carrierBidsList.isEmpty && detailData.isNotEmpty) {
        final rootMap = detailData['data'] is Map
            ? Map<String, dynamic>.from(detailData['data'])
            : detailData;
        final rawItem = rootMap['delivery'] is Map
            ? Map<String, dynamic>.from(rootMap['delivery'])
            : rootMap['request'] is Map
            ? Map<String, dynamic>.from(rootMap['request'])
            : rootMap;
        final carriers =
            rawItem['invitedCarriers'] ??
            rawItem['carriers'] ??
            rawItem['carrierIds'];
        if (carriers is List && carriers.isNotEmpty) {
          carrierBidsList.assignAll(
            carriers.whereType<Map>().map((c) {
              final carrierMap = Map<String, dynamic>.from(c);
              final name = _text(
                carrierMap['companyName'] ??
                    carrierMap['name'] ??
                    carrierMap['carrierName'],
              );
              return CarrierBidModel(
                id: _text(carrierMap['_id'] ?? carrierMap['id']),
                carrierName: name.isNotEmpty ? name : 'Carrier',
                rating: 0,
                bidAmount: 'Pending',
                isBestRate: false,
                deliveryDays: '',
                status: 'Pending',
                isAwarded: false,
                submittedDate: 'Pending',
                carrierNotes: '',
              );
            }),
          );
        }
      }

      if (detailData.isNotEmpty) {
        final rootMap = detailData['data'] is Map
            ? Map<String, dynamic>.from(detailData['data'])
            : detailData;
        final rawItem = rootMap['delivery'] is Map
            ? Map<String, dynamic>.from(rootMap['delivery'])
            : rootMap['request'] is Map
            ? Map<String, dynamic>.from(rootMap['request'])
            : rootMap;

        if (rawItem.isNotEmpty) {
          final form = _map(rawItem['formDetails']);
          final sched = _map(rawItem['deliverySchedule']);
          final info = _map(rawItem['deliveryInformation']);
          final pocDetails = _map(rawItem['receivingPocDetails']);
          final project = _map(rawItem['project'] ?? rawItem['lead']);
          final route = _map(rawItem['route']);
          final loadSize = _map(rawItem['loadSize']);
          final poc = _map(rawItem['receivingPoc'] ?? rawItem['poc']);
          final delType = _map(rawItem['deliveryTypeAndSize']);

          final descVal = _text(
            form['loadDescription'] ??
                form['description'] ??
                info['description'] ??
                rawItem['description'] ??
                rawItem['itemDescription'],
          );

          final rawWeight =
              form['loadWeight'] ??
              loadSize['weight'] ??
              rawItem['weight'] ??
              delType['totalWeight'];
          final weightVal = rawWeight == null
              ? '-'
              : '${_number(rawWeight)} lbs';

          final dimVal = _formatDimensions(
            form['dimensions'] ??
                loadSize['dimensions'] ??
                rawItem['dimensions'],
          );

          final distVal = _text(
            form['distance'] ?? route['distance'] ?? rawItem['distance'],
          );

          final matVal = _formatListOrString(
            form['materialType'] ??
                info['materialCategory'] ??
                rawItem['materialType'] ??
                rawItem['material'],
          );

          final eqVal = _formatListOrString(
            form['loadingEquipment'] ??
                rawItem['equipmentRequirement'] ??
                rawItem['equipment'] ??
                rawItem['loadingEquipment'],
          );

          final pickupLoc = _text(
            form['pickupLocation'] ??
                sched['pickupAddress'] ??
                rawItem['pickupLocation'] ??
                route['from'] ??
                route['pickupLocation'],
          );

          final deliveryLoc = _text(
            form['deliveryLocation'] ??
                sched['dropoffAddress'] ??
                rawItem['deliveryLocation'] ??
                rawItem['siteLocation'] ??
                route['to'] ??
                route['deliveryLocation'],
          );

          final pDate =
              form['pickupDate'] ??
              sched['pickupDate'] ??
              info['pickupDate'] ??
              rawItem['pickupDate'];
          final pTime = form['pickupTime'] ?? rawItem['pickupTime'];
          final pickupDateStr = _formatDateTimeStr(pDate, pTime);

          final dDate =
              form['deliveryDate'] ??
              sched['deliveryDate'] ??
              rawItem['deliveryDate'];
          final dTime = form['deliveryTime'] ?? rawItem['deliveryTime'];
          final deliveryDateStr = _formatDateTimeStr(dDate, dTime);

          final pocNameStr = _text(
            form['receivingPoc'] ??
                pocDetails['receivingPoc'] ??
                poc['name'] ??
                rawItem['pocName'] ??
                rawItem['receivingPocName'],
          );
          final pocPhoneStr = _text(
            form['pickupContactPhone'] ??
                pocDetails['pickupContactPhone'] ??
                poc['phone'] ??
                rawItem['pocPhone'] ??
                rawItem['receivingPocPhone'],
          );

          final specReq = _text(
            form['specialRequirements'] ??
                rawItem['specialRequirements'] ??
                rawItem['requirements'],
          );
          final addNotes = _text(
            form['additionalNotes'] ??
                rawItem['additionalNotes'] ??
                rawItem['notes'],
          );

          detailLoadItem.value = FreightLoadItemModel(
            id: _text(rawItem['deliveryId'] ?? rawItem['_id'] ?? rawItem['id']),
            requestId: _text(
              rawItem['deliveryNumber'] ??
                  rawItem['requestId'] ??
                  rawItem['_id'],
            ),
            requestedDate: _date(
              rawItem['requestedAt'] ?? rawItem['createdAt'],
            ),
            project: _text(
              rawItem['projectName'] ??
                  project['projectName'] ??
                  project['name'],
            ),
            description: descVal,
            routeFrom: pickupLoc,
            routeTo: deliveryLoc,
            pickupDate: pickupDateStr,
            deliveryDate: deliveryDateStr,
            bids: rawItem['awardedBidAmount'] == null
                ? rawItem['bidCount'] == null
                      ? '-'
                      : '${rawItem['bidCount']}'
                : _money(rawItem['awardedBidAmount']),
            status: _status(rawItem['status']),
            loadWeight: weightVal,
            packageCount:
                form['packageCount'] == null && loadSize['packageCount'] == null
                ? ''
                : '${form['packageCount'] ?? loadSize['packageCount']} packages',
            dimensions: dimVal,
            distance: distVal,
            materialType: matVal,
            equipment: eqVal,
            receivingPocName: pocNameStr,
            receivingPocPhone: pocPhoneStr,
            specialRequirements: specReq,
            additionalNotes: addNotes,
          );
        }
      }
    } catch (error) {
      errorMessage.value = error.toString();
    } finally {
      isDetailsLoading.value = false;
    }
  }

  void showAwardLoadDialog([CarrierBidModel? carrier]) => Get.dialog(
    AwardLoadDialog(
      carrierName: carrier?.carrierName ?? 'Carrier',
      awardAmount: carrier?.bidAmount ?? r'$0',
      isBestRate: carrier?.isBestRate ?? true,
      project: detailLoadItem.value?.project ?? '',
      onConfirm: carrier == null || carrier.id.isEmpty
          ? null
          : () async {
              try {
                await repository.selectBid(carrier.id);
                await loadCarrierBidsData(selectedLoadId.value);
                await loadData();
                CommonSnackbar.showSuccess(
                  title: 'Load Awarded',
                  message: '${carrier.carrierName} has been awarded this load.',
                );
                return true;
              } catch (error) {
                CommonSnackbar.showError(
                  title: 'Award failed',
                  message: error.toString(),
                );
                return false;
              }
            },
    ),
  );

  void showRequestRevisionDialog([CarrierBidModel? carrier]) => Get.dialog(
    RequestRevisionDialog(
      carrierName: carrier?.carrierName ?? 'Carrier',
      currentBidAmount: carrier?.bidAmount ?? r'$0',
      onConfirm: carrier == null || carrier.id.isEmpty
          ? null
          : (targetAmount, message) async {
              try {
                await repository.requestBidResubmit(
                  carrier.id,
                  targetAmount: targetAmount,
                  message: message,
                );
                await loadCarrierBidsData(selectedLoadId.value);
                CommonSnackbar.showSuccess(
                  title: 'Revision Requested',
                  message: 'Revision request sent to ${carrier.carrierName}.',
                );
                return true;
              } catch (error) {
                CommonSnackbar.showError(
                  title: 'Revision request failed',
                  message: error.toString(),
                );
                return false;
              }
            },
    ),
  );

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : {};
  String _text(dynamic value) {
    if (value == null) return '-';
    final str = value.toString().trim();
    if (str.isEmpty || str == 'null' || str == 'undefined') return '-';
    return str;
  }

  String _formatDateTimeStr(dynamic dateVal, dynamic timeVal) {
    if (dateVal == null ||
        dateVal.toString().isEmpty ||
        dateVal.toString() == '-')
      return '-';
    final date = DateTime.tryParse(dateVal.toString())?.toLocal();
    if (date == null) return dateVal.toString();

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
    final monthStr = months[date.month - 1];
    final formattedDate = '$monthStr ${date.day}, ${date.year}';
    final tStr = timeVal?.toString().trim() ?? '';
    if (tStr.isNotEmpty && tStr != '-') {
      return '$formattedDate at $tStr';
    }
    return formattedDate;
  }

  String formatCurrency(dynamic value) {
    if (value == null) return 'N/A';
    final strVal = value.toString().replaceAll(RegExp(r'[^\d.]'), '');
    final numVal = num.tryParse(strVal);
    if (numVal == null) return value.toString();
    final formatted = numVal
        .toStringAsFixed(numVal % 1 == 0 ? 0 : 2)
        .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    return '\$$formatted';
  }

  String _formatSubmittedDate(dynamic dateVal) {
    if (dateVal == null ||
        dateVal.toString().isEmpty ||
        dateVal.toString() == '-')
      return '';
    final dt = DateTime.tryParse(dateVal.toString())?.toLocal();
    if (dt == null) return dateVal.toString();
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    return '$d/$m/$y';
  }

  String _money(dynamic value) {
    final amount = value is num ? value : num.tryParse('$value');
    return amount == null ? '-' : '\$${amount.toStringAsFixed(0)}';
  }

  int _integer(dynamic value, {required int fallback}) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? fallback;

  String _number(dynamic value) {
    final number = value is num ? value : num.tryParse('$value');
    if (number == null) return '-';
    final parts = number.toStringAsFixed(number % 1 == 0 ? 0 : 1).split('.');
    final formatted = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return parts.length == 1 ? formatted : '$formatted.${parts.last}';
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse((value ?? '').toString())?.toLocal();
    return date == null
        ? '-'
        : '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}';
  }

  String _status(dynamic value) => (value ?? 'Unknown')
      .toString()
      .replaceAll('_', ' ')
      .split(' ')
      .map(
        (word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
      )
      .join(' ');

  String _formatDimensions(dynamic val) {
    if (val == null) return '-';
    if (val is Map) {
      final l = val['lengthFeet'] ?? val['length'] ?? val['l'] ?? val['L'];
      final w = val['widthFeet'] ?? val['width'] ?? val['w'] ?? val['W'];
      final h = val['heightFeet'] ?? val['height'] ?? val['h'] ?? val['H'];
      if (l != null || w != null || h != null) {
        return "${l ?? 0}' L x ${w ?? 0}' W x ${h ?? 0}' H";
      }
      final cleanValues = val.values.where((v) => v != null).join(' x ');
      return cleanValues.isEmpty ? '-' : cleanValues;
    }
    if (val is List) {
      if (val.isEmpty) return '-';
      if (val.length >= 3) {
        return "${val[0]}' L x ${val[1]}' W x ${val[2]}' H";
      }
      return val.join(' x ');
    }
    final str = val.toString().trim();
    if (str.isEmpty || str == '{}' || str == '[]' || str == 'null') return '-';
    return str;
  }

  String _formatListOrString(dynamic val) {
    if (val == null) return '-';
    if (val is List) {
      if (val.isEmpty) return '-';
      return val
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .join(', ');
    }
    final str = val.toString().trim();
    if (str.isEmpty || str == '[]' || str == 'null') return '-';
    if (str.startsWith('[') && str.endsWith(']')) {
      final clean = str
          .substring(1, str.length - 1)
          .replaceAll('"', '')
          .replaceAll("'", '');
      return clean.trim().isEmpty ? '-' : clean.trim();
    }
    return str;
  }
}
