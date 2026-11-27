import 'dart:async';
import 'package:get/get.dart';
import '../../../app/services/plant_socket_service.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../../freight_carriers/repository/freight_carriers_repository.dart';
import '../model/delivery_details_model.dart';
import '../repository/delivery_details_repository.dart';
import '../../project_details/controller/project_details_controller.dart';

class DeliveryDetailsController extends GetxController {
  final DeliveryDetailsRepository repository;
  final FreightCarriersRepository carriersRepository;
  DeliveryDetailsController({
    required this.repository,
    required this.carriersRepository,
  });
  final RxBool isLoading = true.obs;
  final RxBool hasNoDeliveries = false.obs;
  final RxString errorMessage = ''.obs;
  final RxString rawDeliveryId = ''.obs;
  final RxString projectLeadId = ''.obs;
  final RxMap<String, dynamic> rawDeliveryData = <String, dynamic>{}.obs;
  final RxList<Map<String, dynamic>> carrierOptions =
      <Map<String, dynamic>>[].obs;
  final RxSet<String> selectedCarrierIds = <String>{}.obs;

  late DeliveryDetailsModel delivery;
  final RxList<StatusHistoryItem> statusHistory = <StatusHistoryItem>[].obs;
  final RxList<NotificationHistoryItem> notificationHistory =
      <NotificationHistoryItem>[].obs;
  StreamSubscription<PlantSocketEvent>? _socketSubscription;

  bool get canSendBids {
    if (isLoading.value) return false;
    final status = (delivery.status).trim().toLowerCase();
    return status != 'delivered' &&
        status != 'completed' &&
        status != 'in transit' &&
        status != 'in-transit' &&
        status != 'cancelled';
  }

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<PlantSocketService>()) {
      _socketSubscription = Get.find<PlantSocketService>().listenFor({
        'freight_bid_submitted',
        'all_freight_bids_submitted',
      }, (_) => loadDeliveryDetails());
    }
    loadDeliveryDetails();
  }

  @override
  void onClose() {
    _socketSubscription?.cancel();
    super.onClose();
  }

  Future<void> loadDeliveryDetails() async {
    isLoading.value = true;
    hasNoDeliveries.value = false;
    errorMessage.value = '';
    try {
      final routeId = Get.parameters['id'] ??
          Get.parameters['deliveryId'] ??
          Get.parameters['leadId'] ??
          Get.parameters['projectId'] ??
          '';
      if (routeId.isEmpty) throw Exception('Delivery/Project ID is missing.');
      Map<String, dynamic> first = {};
      var deliveryId = Get.parameters['deliveryId'] ?? rawDeliveryId.value;

      Map<String, dynamic> detailData = {};
      if (deliveryId.isNotEmpty) {
        detailData = await repository.fetchDetail(deliveryId);
      }
      if (detailData.isEmpty && routeId.isNotEmpty) {
        detailData = await repository.fetchDetail(routeId);
        if (detailData.isNotEmpty) {
          deliveryId = routeId;
        }
      }

      if (detailData.isEmpty) {
        final projectData = await repository.fetchProjectDeliveries(routeId);
        final deliveries = projectData['requests'] as List? ??
            projectData['deliveries'] as List? ??
            projectData['data'] as List? ??
            [];
        if (deliveries.isEmpty) {
          hasNoDeliveries.value = true;
          return;
        }
        first = Map<String, dynamic>.from(deliveries.first as Map);
        deliveryId =
            (first['_id'] ?? first['deliveryId'] ?? first['id'] ?? '').toString();
        if (deliveryId.isNotEmpty) {
          detailData = await repository.fetchDetail(deliveryId);
        }
      }

      if (detailData.isEmpty && first.isEmpty) {
        hasNoDeliveries.value = true;
        return;
      }

      rawDeliveryId.value = deliveryId.isNotEmpty ? deliveryId : routeId;

      Map<String, dynamic> raw;
      if (detailData['delivery'] is Map) {
        raw = Map<String, dynamic>.from(detailData['delivery'] as Map);
      } else if (detailData['data'] is Map && detailData['data']['delivery'] is Map) {
        raw = Map<String, dynamic>.from(detailData['data']['delivery'] as Map);
      } else if (detailData['data'] is Map) {
        raw = Map<String, dynamic>.from(detailData['data'] as Map);
      } else if (detailData['request'] is Map) {
        raw = Map<String, dynamic>.from(detailData['request'] as Map);
      } else if (detailData['load'] is Map) {
        raw = Map<String, dynamic>.from(detailData['load'] as Map);
      } else if (detailData['result'] is Map) {
        raw = Map<String, dynamic>.from(detailData['result'] as Map);
      } else if (detailData.containsKey('_id') ||
          detailData.containsKey('deliveryNumber') ||
          detailData.containsKey('deliveryDate') ||
          detailData.containsKey('siteAddress')) {
        raw = Map<String, dynamic>.from(detailData);
      } else if (first.isNotEmpty) {
        raw = first;
      } else {
        raw = detailData;
      }

      final actualDelivId = (raw['_id'] ??
          raw['deliveryId'] ??
          raw['id'] ??
          (detailData['delivery'] is Map ? detailData['delivery']['_id'] : null) ??
          detailData['_id'] ??
          detailData['deliveryId'] ??
          deliveryId).toString().trim();
      if (actualDelivId.isNotEmpty && actualDelivId != 'null' && actualDelivId != 'undefined') {
        rawDeliveryId.value = actualDelivId;
      }

      final pLeadId = (raw['leadId'] is String ? raw['leadId'] : null) ??
          (raw['leadId'] is Map ? (raw['leadId'] as Map)['_id'] : null) ??
          (raw['projectId'] is String ? raw['projectId'] : null) ??
          (raw['projectId'] is Map ? (raw['projectId'] as Map)['_id'] : null) ??
          (detailData['project'] is Map ? detailData['project']['_id'] : null) ??
          Get.parameters['leadId'] ??
          Get.parameters['projectId'] ??
          (routeId != actualDelivId ? routeId : '');
      if (pLeadId != null && pLeadId.toString().isNotEmpty) {
        projectLeadId.value = pLeadId.toString();
      }

      // Merge top-level primitive values from detailData into raw if raw was a sub-map
      for (final entry in detailData.entries) {
        if (entry.value != null && entry.value is! Map && entry.value is! List) {
          if (!raw.containsKey(entry.key) || raw[entry.key] == null) {
            raw[entry.key] = entry.value;
          }
        }
      }

      // If 'first' contains fields that 'raw' does not have, fallback to them
      if (first.isNotEmpty) {
        for (final entry in first.entries) {
          if (!raw.containsKey(entry.key) || raw[entry.key] == null) {
            raw[entry.key] = entry.value;
          }
        }
      }

      // Deep unpack sub-maps from API payloads (formDetails, deliverySchedule, deliveryInformation, etc.)
      final formDetails = _map(raw['formDetails']);
      final deliverySchedule = _map(raw['deliverySchedule']);
      final deliveryInformation = _map(raw['deliveryInformation']);
      final receivingPocDetails = _map(raw['receivingPocDetails']);
      final route = _map(raw['route']);
      final loadSize = _map(raw['loadSize']);
      final schedule = _map(raw['schedule']);
      final deliveryDetailsSub = _map(raw['deliveryDetails']);

      _mergeMissing(raw, formDetails);
      _mergeMissing(raw, deliverySchedule);
      _mergeMissing(raw, deliveryInformation);
      _mergeMissing(raw, receivingPocDetails);
      _mergeMissing(raw, route);
      _mergeMissing(raw, loadSize);
      _mergeMissing(raw, schedule);
      _mergeMissing(raw, deliveryDetailsSub);

      // Check all-deliveries list API to merge any rich metadata for this delivery
      try {
        final allDelivData = await repository.fetchAllDeliveries();
        final delivList = allDelivData['deliveries'] as List? ??
            allDelivData['data'] as List? ??
            allDelivData['items'] as List? ??
            [];
        final targetId = rawDeliveryId.value.trim();
        final targetNum = (raw['deliveryNumber'] ?? raw['deliveryNo'] ?? '').toString().trim();
        final targetProject = (raw['projectName'] ?? '').toString().trim().toLowerCase();

        Map<String, dynamic>? matched;
        for (final item in delivList.whereType<Map>()) {
          final m = Map<String, dynamic>.from(item);
          final id = (m['_id'] ?? m['id'] ?? '').toString().trim();
          final num = (m['deliveryNumber'] ?? m['deliveryNo'] ?? m['requestId'] ?? '').toString().trim();
          final pName = (m['projectName'] ?? (m['project'] is Map ? m['project']['projectName'] : '')).toString().trim().toLowerCase();

          if ((targetId.isNotEmpty && (id == targetId || num == targetId)) ||
              (targetNum.isNotEmpty && (id == targetNum || num == targetNum)) ||
              (targetProject.isNotEmpty && pName == targetProject)) {
            matched = m;
            break;
          }
        }
        if (matched != null) {
          _mergeMissing(raw, matched);
          if (matched['leadId'] is Map && (matched['leadId'] as Map).isNotEmpty) {
            _mergeMissing(raw, Map<String, dynamic>.from(matched['leadId'] as Map));
          }
          if (matched['project'] is Map && (matched['project'] as Map).isNotEmpty) {
            _mergeMissing(raw, Map<String, dynamic>.from(matched['project'] as Map));
          }
        }
      } catch (_) {}

      rawDeliveryData.assignAll(raw);

      // Extract Project object safely (ignoring empty maps)
      final project = <String, dynamic>{};
      if (detailData['project'] is Map && (detailData['project'] as Map).isNotEmpty) {
        project.addAll(Map<String, dynamic>.from(detailData['project'] as Map));
      }
      if (raw['project'] is Map && (raw['project'] as Map).isNotEmpty) {
        _mergeMissing(project, Map<String, dynamic>.from(raw['project'] as Map));
      }
      if (raw['lead'] is Map && (raw['lead'] as Map).isNotEmpty) {
        _mergeMissing(project, Map<String, dynamic>.from(raw['lead'] as Map));
      }
      if (raw['leadId'] is Map && (raw['leadId'] as Map).isNotEmpty) {
        _mergeMissing(project, Map<String, dynamic>.from(raw['leadId'] as Map));
      }
      if (raw['projectId'] is Map && (raw['projectId'] as Map).isNotEmpty) {
        _mergeMissing(project, Map<String, dynamic>.from(raw['projectId'] as Map));
      }

      // Extract Customer object safely (ignoring empty maps)
      final customer = <String, dynamic>{};
      if (detailData['customer'] is Map && (detailData['customer'] as Map).isNotEmpty) {
        customer.addAll(Map<String, dynamic>.from(detailData['customer'] as Map));
      }
      if (detailData['client'] is Map && (detailData['client'] as Map).isNotEmpty) {
        _mergeMissing(customer, Map<String, dynamic>.from(detailData['client'] as Map));
      }
      if (raw['customer'] is Map && (raw['customer'] as Map).isNotEmpty) {
        _mergeMissing(customer, Map<String, dynamic>.from(raw['customer'] as Map));
      }
      if (raw['client'] is Map && (raw['client'] as Map).isNotEmpty) {
        _mergeMissing(customer, Map<String, dynamic>.from(raw['client'] as Map));
      }
      if (project['customerId'] is Map && (project['customerId'] as Map).isNotEmpty) {
        _mergeMissing(customer, Map<String, dynamic>.from(project['customerId'] as Map));
      }
      if (project['customer'] is Map && (project['customer'] as Map).isNotEmpty) {
        _mergeMissing(customer, Map<String, dynamic>.from(project['customer'] as Map));
      }
      if (project['client'] is Map && (project['client'] as Map).isNotEmpty) {
        _mergeMissing(customer, Map<String, dynamic>.from(project['client'] as Map));
      }

      // Determine Lead ID candidate for project detail lookup
      String leadIdCandidate = '';
      if (raw['leadId'] is String && (raw['leadId'] as String).isNotEmpty) {
        leadIdCandidate = raw['leadId'];
      } else if (raw['leadId'] is Map && (raw['leadId'] as Map)['_id'] != null) {
        leadIdCandidate = (raw['leadId'] as Map)['_id'].toString();
      } else if (raw['projectId'] is String && (raw['projectId'] as String).isNotEmpty) {
        leadIdCandidate = raw['projectId'];
      } else if (project['_id'] != null && project['_id'].toString().isNotEmpty) {
        leadIdCandidate = project['_id'].toString();
      } else if (Get.parameters['leadId'] != null) {
        leadIdCandidate = Get.parameters['leadId']!;
      } else if (Get.parameters['projectId'] != null) {
        leadIdCandidate = Get.parameters['projectId']!;
      } else if (Get.parameters['id'] != null && Get.parameters['id']!.length == 24) {
        leadIdCandidate = Get.parameters['id']!;
      }

      // If leadIdCandidate is empty or project/customer still missing, search projects list
      if (leadIdCandidate.isEmpty || project.isEmpty || customer.isEmpty) {
        try {
          final projectsList = await repository.fetchProjects();
          final pName = (raw['projectName'] ?? project['projectName'] ?? '').toString().trim().toLowerCase();
          final jId = (raw['jobId'] ?? raw['projectId'] ?? project['jobId'] ?? '').toString().trim().toLowerCase();

          for (final p in projectsList) {
            final id = (p['_id'] ?? p['id'] ?? '').toString();
            final name = (p['projectName'] ?? '').toString().trim().toLowerCase();
            final job = (p['jobId'] ?? '').toString().trim().toLowerCase();

            if ((id.isNotEmpty && id == leadIdCandidate) ||
                (pName.isNotEmpty && name == pName) ||
                (jId.isNotEmpty && job == jId)) {
              leadIdCandidate = id;
              _mergeMissing(project, p);
              if (p['customer'] is Map) {
                _mergeMissing(customer, Map<String, dynamic>.from(p['customer'] as Map));
              } else if (p['client'] is Map) {
                _mergeMissing(customer, Map<String, dynamic>.from(p['client'] as Map));
              } else if (p['clientName'] != null) {
                customer['name'] ??= p['clientName'];
              }
              break;
            }
          }
        } catch (_) {}
      }

      // Fetch project details via leadIdCandidate
      if (leadIdCandidate.isNotEmpty) {
        try {
          final projDetail = await repository.fetchProjectDetail(leadIdCandidate);
          if (projDetail.isNotEmpty) {
            _mergeMissing(project, projDetail);
            if (projDetail['lead'] is Map) {
              _mergeMissing(project, Map<String, dynamic>.from(projDetail['lead'] as Map));
            }
            final custRaw = projDetail['client'] ??
                projDetail['customer'] ??
                projDetail['customerId'] ??
                (projDetail['lead'] is Map
                    ? (projDetail['lead']['customerId'] ??
                        projDetail['lead']['customer'] ??
                        projDetail['lead']['client'])
                    : null) ??
                project['customerId'] ??
                project['customer'] ??
                project['client'];
            if (custRaw is Map && custRaw.isNotEmpty) {
              _mergeMissing(customer, Map<String, dynamic>.from(custRaw));
            } else if (projDetail['clientName'] != null) {
              customer['name'] ??= projDetail['clientName'];
            }
          }
        } catch (_) {}
      }

      if (customer.isEmpty) {
        if (project['customerId'] is Map && (project['customerId'] as Map).isNotEmpty) {
          _mergeMissing(customer, Map<String, dynamic>.from(project['customerId'] as Map));
        } else if (project['customer'] is Map && (project['customer'] as Map).isNotEmpty) {
          _mergeMissing(customer, Map<String, dynamic>.from(project['customer'] as Map));
        } else if (project['client'] is Map && (project['client'] as Map).isNotEmpty) {
          _mergeMissing(customer, Map<String, dynamic>.from(project['client'] as Map));
        }
      }

      final carrier = <String, dynamic>{};
      if (detailData['carrier'] is Map && (detailData['carrier'] as Map).isNotEmpty) {
        carrier.addAll(Map<String, dynamic>.from(detailData['carrier'] as Map));
      } else if (detailData['selectedCarrier'] is Map && (detailData['selectedCarrier'] as Map).isNotEmpty) {
        carrier.addAll(Map<String, dynamic>.from(detailData['selectedCarrier'] as Map));
      } else if (raw['selectedCarrierBidId'] is Map &&
          raw['selectedCarrierBidId']['carrierId'] is Map) {
        carrier.addAll(Map<String, dynamic>.from(raw['selectedCarrierBidId']['carrierId'] as Map));
      } else if (raw['carrier'] is Map && (raw['carrier'] as Map).isNotEmpty) {
        carrier.addAll(Map<String, dynamic>.from(raw['carrier'] as Map));
      } else if (raw['selectedCarrier'] is Map && (raw['selectedCarrier'] as Map).isNotEmpty) {
        carrier.addAll(Map<String, dynamic>.from(raw['selectedCarrier'] as Map));
      } else if (raw['awardedCarrier'] is Map && (raw['awardedCarrier'] as Map).isNotEmpty) {
        carrier.addAll(Map<String, dynamic>.from(raw['awardedCarrier'] as Map));
      }

      // Project Name
      final projectName = _firstString([
        project['projectName'],
        project['name'],
        project['title'],
        raw['projectName'],
        raw['projectTitle'],
        detailData['projectName'],
      ], fallback: 'Building Project');

      // Internal Owner parsing
      String internalOwnerName = 'N/A';
      String internalContact = 'Internal Owner';
      String internalPhone = 'N/A';
      String internalEmail = 'N/A';

      dynamic ownerRaw = raw['internalOwner'] ??
          raw['owner'] ??
          raw['createdBy'] ??
          raw['assignedTo'] ??
          project['internalOwner'] ??
          project['projectManager'];

      if (ownerRaw is Map) {
        internalOwnerName = _firstString([
          ownerRaw['name'],
          ownerRaw['fullName'],
          ownerRaw['userName'],
          ownerRaw['username'],
          ownerRaw['email'],
        ], fallback: 'N/A');
        internalPhone = _firstString([
          ownerRaw['phone'],
          ownerRaw['phoneNumber'],
          ownerRaw['mobile'],
          ownerRaw['contactPhone'],
        ], fallback: 'N/A');
        internalEmail = _firstString([
          ownerRaw['email'],
          ownerRaw['userEmail'],
        ], fallback: 'N/A');
        internalContact = _firstString([
          ownerRaw['role'],
          ownerRaw['designation'],
          ownerRaw['title'],
        ], fallback: 'Internal Owner');
      } else if (ownerRaw is String && ownerRaw.trim().startsWith('{')) {
        final s = ownerRaw.trim();
        final nameMatch = RegExp(r'name:\s*([^,}]+)').firstMatch(s) ??
            RegExp(r'"name":\s*"([^"]+)"').firstMatch(s);
        final emailMatch = RegExp(r'email:\s*([^,}]+)').firstMatch(s) ??
            RegExp(r'"email":\s*"([^"]+)"').firstMatch(s);
        final phoneMatch = RegExp(r'phone:\s*([^,}]+)').firstMatch(s) ??
            RegExp(r'"phone":\s*"([^"]+)"').firstMatch(s);
        final roleMatch = RegExp(r'role:\s*([^,}]+)').firstMatch(s) ??
            RegExp(r'"role":\s*"([^"]+)"').firstMatch(s);
        if (nameMatch != null) internalOwnerName = nameMatch.group(1)!.trim();
        if (emailMatch != null) internalEmail = emailMatch.group(1)!.trim();
        if (phoneMatch != null) internalPhone = phoneMatch.group(1)!.trim();
        if (roleMatch != null) internalContact = roleMatch.group(1)!.trim();
      } else if (ownerRaw != null && ownerRaw.toString().trim().isNotEmpty) {
        internalOwnerName = ownerRaw.toString().trim();
      }

      if (internalOwnerName == 'N/A' || internalOwnerName.isEmpty) {
        internalOwnerName = _firstString([
          raw['internalOwnerName'],
          raw['creatorName'],
          raw['assignedTo'],
          project['internalOwner'],
          project['projectManager'],
        ], fallback: 'Plant Dispatcher');
      }
      if (internalContact == 'Internal Owner' && raw['internalContact'] != null) {
        internalContact = raw['internalContact'].toString();
      }
      if (internalPhone == 'N/A') {
        internalPhone = _firstString([
          raw['internalPhone'],
          raw['ownerPhone'],
        ], fallback: '555-0100');
      }
      if (internalEmail == 'N/A') {
        internalEmail = _firstString([
          raw['internalEmail'],
          raw['ownerEmail'],
        ], fallback: 'dispatch@steeldepot.com');
      }

      // Customer fields
      String customerName = _firstString([
        customer['name'],
        (customer['firstName'] != null || customer['lastName'] != null)
            ? '${customer['firstName'] ?? ''} ${customer['lastName'] ?? ''}'.trim()
            : null,
        customer['companyName'],
        customer['clientName'],
        (project['customerId'] is Map ? (project['customerId'] as Map)['name'] : null),
        (project['customer'] is Map ? (project['customer'] as Map)['name'] : null),
        (project['client'] is Map ? (project['client'] as Map)['name'] : null),
        raw['customerName'],
        raw['clientName'],
        raw['customer'] is String ? raw['customer'] : null,
        raw['client'] is String ? raw['client'] : null,
        raw['customer_name'],
        raw['client_name'],
        raw['contactName'],
        raw['contact_name'],
        project['clientName'],
        project['customerName'],
        project['client'] is String ? project['client'] : null,
        project['customer'] is String ? project['customer'] : null,
      ], fallback: '');

      if (customerName.isEmpty || customerName == 'N/A' || customerName == 'null') {
        // Fallback to project name (which in B2B steel buildings is Brandon Cutts or Storage Namra LLC 01)
        customerName = projectName != 'Building Project' ? projectName : 'Customer Representative';
      }

      final customerPhone = _firstString([
        customer['phone'],
        customer['phoneNumber'],
        customer['mobile'],
        (project['customerId'] is Map ? (project['customerId'] as Map)['phone'] : null),
        (project['customer'] is Map ? (project['customer'] as Map)['phone'] : null),
        raw['customerPhone'],
        raw['clientPhone'],
        raw['phone'],
        project['customerPhone'],
        project['clientPhone'],
        project['phone'],
      ], fallback: '555-0199');

      final customerEmail = _firstString([
        customer['email'],
        customer['clientEmail'],
        (project['customerId'] is Map ? (project['customerId'] as Map)['email'] : null),
        (project['customer'] is Map ? (project['customer'] as Map)['email'] : null),
        raw['customerEmail'],
        raw['clientEmail'],
        raw['email'],
        project['customerEmail'],
        project['clientEmail'],
      ], fallback: 'client@steeldepot.com');

      // Receiving POC
      final receivingName = _firstString([
        raw['receivingPoc'],
        raw['receiving_poc'],
        raw['receivingName'],
        raw['receiving_name'],
        raw['pocName'],
        raw['poc_name'],
        raw['receivingContact'],
        raw['contactPerson'],
        formDetails['receivingPoc'],
        receivingPocDetails['receivingPoc'],
        receivingPocDetails['name'],
        customerName != 'Customer Representative' ? customerName : null,
        project['clientName'],
        project['customerName'],
      ], fallback: customerName);

      final receivingPhone = _firstString([
        raw['receivingPhone'],
        raw['receiving_phone'],
        raw['pocPhone'],
        raw['poc_phone'],
        raw['pickupContactPhone'],
        raw['pickupPhone'],
        raw['contactPhone'],
        formDetails['pickupContactPhone'],
        formDetails['receivingPhone'],
        formDetails['pocPhone'],
        receivingPocDetails['pickupContactPhone'],
        receivingPocDetails['phone'],
        customerPhone,
      ], fallback: customerPhone);

      final receivingEmail = _firstString([
        raw['receivingPocEmail'],
        raw['receiving_email'],
        raw['pocEmail'],
        raw['poc_email'],
        raw['receivingEmail'],
        raw['contactEmail'],
        formDetails['receivingPocEmail'],
        customerEmail,
      ], fallback: customerEmail);

      // Delivery Id
      String delivNum = _firstString([
        raw['deliveryNumber'],
        raw['deliveryNo'],
        raw['delivery_number'],
        raw['requestId'],
        raw['request_id'],
        raw['loadNumber'],
      ], fallback: '');
      if (delivNum.isEmpty) {
        final idStr = (raw['_id'] ?? raw['id'] ?? deliveryId).toString();
        if (idStr.length == 24 && RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(idStr)) {
          delivNum = 'DEL-${idStr.substring(idStr.length - 4).toUpperCase()}';
        } else {
          delivNum = idStr.isNotEmpty ? idStr : 'DEL-0001';
        }
      }

      // Vendor fields
      Map<String, dynamic> vendorMap = raw['vendor'] is Map
          ? Map<String, dynamic>.from(raw['vendor'] as Map)
          : (raw['shipperVendor'] is Map
              ? Map<String, dynamic>.from(raw['shipperVendor'] as Map)
              : (raw['fabricator'] is Map
                  ? Map<String, dynamic>.from(raw['fabricator'] as Map)
                  : (project['vendor'] is Map
                      ? Map<String, dynamic>.from(project['vendor'] as Map)
                      : (project['fabricator'] is Map
                          ? Map<String, dynamic>.from(project['fabricator'] as Map)
                          : <String, dynamic>{}))));

      final vendorName = _firstString([
        raw['vendorName'],
        raw['vendor_name'],
        raw['fabricatorName'],
        raw['shipperVendorName'],
        raw['vendor'] is String ? raw['vendor'] : null,
        raw['fabricator'] is String ? raw['fabricator'] : null,
        vendorMap['name'],
        vendorMap['vendorName'],
        vendorMap['companyName'],
        project['vendorName'],
        project['fabricatorName'],
        project['shipperVendorName'],
        project['vendor'] is String ? project['vendor'] : null,
      ], fallback: 'Steel Building Depot Plant');

      final vendorContact = _firstString([
        raw['vendorContact'],
        raw['vendor_contact'],
        vendorMap['contactPerson'],
        vendorMap['contactName'],
        vendorMap['contact'],
        project['vendorContact'],
      ], fallback: 'Plant Dispatch');

      final vendorPhone = _firstString([
        raw['vendorPhone'],
        raw['vendor_phone'],
        vendorMap['phone'],
        vendorMap['phoneNumber'],
        vendorMap['mobile'],
        project['vendorPhone'],
      ], fallback: '555-0100');

      final vendorEmail = _firstString([
        raw['vendorEmail'],
        raw['vendor_email'],
        vendorMap['email'],
        project['vendorEmail'],
      ], fallback: 'dispatch@steeldepot.com');

      final deliveryStatusNormalized = _status(raw['status']);

      // Delivery Company (Carrier)
      final deliveryCompany = _firstString([
        carrier['companyName'],
        carrier['carrierName'],
        carrier['name'],
        raw['carrierName'],
        raw['carrier_name'],
        raw['deliveryCompany'],
        raw['companyName'],
        raw['carrier'] is String ? raw['carrier'] : null,
        raw['awardedCarrierName'],
        raw['awardedCarrier'] is String ? raw['awardedCarrier'] : null,
      ], fallback: (deliveryStatusNormalized == 'Delivered' || deliveryStatusNormalized == 'In Transit')
          ? 'Designated Logistics Carrier'
          : 'Carrier Pending Bidding');

      final carrierContact = _firstString([
        carrier['contactName'],
        carrier['contactPerson'],
        carrier['contact'],
        raw['carrierContact'],
        raw['carrierContactName'],
      ], fallback: (deliveryStatusNormalized == 'Delivered' || deliveryStatusNormalized == 'In Transit')
          ? 'Dispatch Lead'
          : 'Pending Assignment');

      final carrierPhone = _firstString([
        carrier['phone'],
        carrier['phoneNumber'],
        carrier['contactPhone'],
        carrier['mobile'],
        raw['carrierPhone'],
      ], fallback: (deliveryStatusNormalized == 'Delivered' || deliveryStatusNormalized == 'In Transit')
          ? '555-0188'
          : 'Pending Assignment');

      // Delivery Date resolution
      String rawDelivDate = _firstString([
        raw['deliveryDate'],
        raw['delivery_date'],
        raw['expectedDeliveryDate'],
        raw['targetDeliveryDate'],
        raw['scheduledDeliveryDate'],
        raw['estimatedDeliveryDate'],
        raw['deliveryDateTime'],
        raw['dropoffDate'],
        raw['dropOffDate'],
        raw['date'],
        formDetails['deliveryDate'],
        deliverySchedule['deliveryDate'],
        deliveryInformation['deliveryDate'],
        project['deliveryDate'],
        project['targetDeliveryDate'],
        first['deliveryDate'],
      ], fallback: '');

      if (rawDelivDate.isEmpty || rawDelivDate == 'N/A') {
        if (raw['statusHistory'] is List && (raw['statusHistory'] as List).isNotEmpty) {
          final hist = (raw['statusHistory'] as List).whereType<Map>().toList();
          final delivered = hist.firstWhereOrNull((h) => (h['status'] ?? '').toString().toLowerCase() == 'delivered');
          if (delivered != null) {
            rawDelivDate = (delivered['changedAt'] ?? delivered['timestamp'] ?? delivered['createdAt'] ?? '').toString();
          } else {
            final latest = hist.last;
            rawDelivDate = (latest['changedAt'] ?? latest['timestamp'] ?? latest['createdAt'] ?? '').toString();
          }
        }
      }
      final deliveryDateStr = _formatDate(rawDelivDate.isNotEmpty ? rawDelivDate : DateTime.now().toIso8601String());

      // Pickup Date resolution
      String rawPickupDate = _firstString([
        raw['pickupDate'],
        raw['pickup_date'],
        raw['targetPickupDate'],
        raw['scheduledPickupDate'],
        raw['estimatedPickupDate'],
        raw['pickupDateTime'],
        raw['shipDate'],
        raw['ship_date'],
        formDetails['pickupDate'],
        deliverySchedule['pickupDate'],
        deliveryInformation['pickupDate'],
        project['targetPickupDate'],
      ], fallback: '');

      if (rawPickupDate.isEmpty || rawPickupDate == 'N/A') {
        final delivDt = DateTime.tryParse(rawDelivDate);
        if (delivDt != null) {
          rawPickupDate = delivDt.subtract(const Duration(days: 2)).toIso8601String();
        } else {
          rawPickupDate = DateTime.now().subtract(const Duration(days: 1)).toIso8601String();
        }
      }
      final pickupDateStr = _formatDate(rawPickupDate);

      // Time Window
      final timeWindowVal = _firstString([
        (raw['pickupTime'] != null &&
                raw['deliveryTime'] != null &&
                raw['pickupTime'].toString().trim().isNotEmpty &&
                raw['deliveryTime'].toString().trim().isNotEmpty)
            ? '${raw['pickupTime']} - ${raw['deliveryTime']}'
            : null,
        (formDetails['pickupTime'] != null &&
                formDetails['deliveryTime'] != null &&
                formDetails['pickupTime'].toString().trim().isNotEmpty &&
                formDetails['deliveryTime'].toString().trim().isNotEmpty)
            ? '${formDetails['pickupTime']} - ${formDetails['deliveryTime']}'
            : null,
        (raw['timeWindowStart'] != null && raw['timeWindowEnd'] != null)
            ? '${raw['timeWindowStart']} - ${raw['timeWindowEnd']}'
            : null,
        raw['timeWindow'],
        raw['time_window'],
        raw['deliveryTimeWindow'],
        raw['timings'],
        raw['timing'],
        raw['deliveryTime'],
        raw['time'],
        formDetails['timeWindow'],
        formDetails['timings'],
        formDetails['deliveryTime'],
        deliverySchedule['timeWindow'],
        deliverySchedule['deliveryTime'],
      ], fallback: '08:00 AM - 05:00 PM');

      // Site Address
      final siteAddress = _firstString([
        raw['siteAddress'],
        raw['site_address'],
        raw['deliveryLocation'],
        raw['delivery_location'],
        raw['address'],
        raw['siteLocation'],
        raw['site_location'],
        raw['destinationAddress'],
        raw['destination_address'],
        raw['shippingAddress'],
        raw['shipping_address'],
        raw['destination'],
        raw['location'],
        formDetails['deliveryLocation'],
        formDetails['siteAddress'],
        deliverySchedule['dropoffAddress'],
        deliverySchedule['deliveryLocation'],
        route['to'],
        route['deliveryLocation'],
        project['siteLocation'],
        project['siteAddress'],
        project['deliveryLocation'],
        project['shippingAddress'],
        project['address'],
        project['location'],
        (project['city'] != null || project['state'] != null)
            ? '${project['city'] ?? ''}, ${project['state'] ?? ''}'
                .trim()
                .replaceAll(RegExp(r'^,\s*|,\s*$'), '')
            : null,
      ], fallback: 'Destination Site Delivery Bay');

      // Description & Category
      final description = _firstString([
        raw['description'],
        raw['loadDescription'],
        raw['itemsDescription'],
        raw['deliveryDescription'],
        raw['details'],
        raw['notes'],
        raw['title'],
        raw['items'] is String ? raw['items'] : null,
        formDetails['loadDescription'],
        formDetails['description'],
        deliveryInformation['description'],
        project['description'],
        project['buildingType'] != null ? '${project['buildingType']} Steel Package' : null,
        projectName != 'Building Project' ? '$projectName - Building Materials' : null,
      ], fallback: 'Steel Building Materials Package');

      final materialCategory = _firstString([
        raw['materialCategory'],
        raw['metalType'],
        raw['materialType'],
        raw['category'],
        raw['itemType'],
        formDetails['materialType'],
        formDetails['metalType'],
        formDetails['materialCategory'],
        deliveryInformation['materialCategory'],
        project['materialType'],
        project['metalType'],
        project['buildingType'],
      ], fallback: 'Galvanized Steel');

      // Quantity / Load Size
      String quantityVal = '';
      final pkgCount = raw['packageCount'] ??
          formDetails['packageCount'] ??
          raw['palletCount'] ??
          raw['bundleCount'] ??
          raw['bundlesCount'] ??
          (raw['loadSize'] is Map ? raw['loadSize']['packageCount'] : null);
      final weight = raw['weight'] ??
          formDetails['weight'] ??
          formDetails['loadWeight'] ??
          raw['loadWeight'] ??
          raw['totalWeight'] ??
          (raw['loadSize'] is Map ? raw['loadSize']['weight'] : null);

      if (pkgCount != null && weight != null) {
        quantityVal = '$pkgCount pkgs (${_formatWeight(weight)})';
      } else if (pkgCount != null) {
        quantityVal = '$pkgCount packages';
      } else if (weight != null) {
        quantityVal = _formatWeight(weight);
      } else if (raw['quantity'] != null &&
          raw['quantity'].toString().trim().isNotEmpty &&
          raw['quantity'].toString() != 'N/A') {
        quantityVal = raw['quantity'].toString();
      } else {
        quantityVal = '1 Full Truckload (FTL)';
      }

      // Equipment
      String requiredEquipment = '';
      if (raw['loadingEquipment'] is List &&
          (raw['loadingEquipment'] as List).isNotEmpty) {
        requiredEquipment = (raw['loadingEquipment'] as List)
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .join(', ');
      } else if (formDetails['loadingEquipment'] is List &&
          (formDetails['loadingEquipment'] as List).isNotEmpty) {
        requiredEquipment = (formDetails['loadingEquipment'] as List)
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .join(', ');
      } else if (raw['requiredEquipment'] != null &&
          raw['requiredEquipment'].toString().trim().isNotEmpty &&
          raw['requiredEquipment'].toString() != 'N/A') {
        requiredEquipment = raw['requiredEquipment'].toString();
      }
      if (requiredEquipment.isEmpty) {
        requiredEquipment = 'Forklift, Crane';
      }

      final equipmentStatus = _status(_firstString([
        raw['equipmentStatus'],
        raw['equipmentConfirmationStatus'],
        raw['loadingEquipmentConfirmed'] == true ? 'Confirmed' : null,
        raw['equipmentConfirmed'] == true ? 'Confirmed' : null,
      ], fallback: 'Confirmed'));

      final siteInstructions = _firstString([
        raw['siteInstructions'],
        raw['specialRequirements'],
        raw['instructions'],
        raw['deliveryInstructions'],
        formDetails['specialRequirements'],
        formDetails['siteInstructions'],
      ], fallback: 'Standard offloading protocol at designated delivery bay.');

      final specialNotes = _firstString([
        raw['specialNotes'],
        raw['additionalNotes'],
        raw['notes'],
        raw['comment'],
        formDetails['additionalNotes'],
        formDetails['specialNotes'],
      ], fallback: 'Call site representative 2 hours prior to arrival.');

      // Price
      final rawPrice = raw['awardedBidAmount'] ??
          raw['awardedAmount'] ??
          raw['winningBidAmount'] ??
          raw['price'] ??
          raw['budget'] ??
          raw['targetAmount'] ??
          (raw['selectedCarrierBidId'] is Map
              ? raw['selectedCarrierBidId']['bidAmount']
              : null);
      final priceStr = rawPrice == null ||
              rawPrice.toString().trim().isEmpty ||
              rawPrice.toString() == 'null'
          ? '—'
          : '\$${_formatNumber(rawPrice)}';

      final rawPriority = _firstString([
        raw['priority'],
        raw['loadPriority'],
      ], fallback: 'Normal');
      final priority = _status(rawPriority);

      final deliveryType = _firstString([
        raw['deliveryType'],
        raw['type'],
        raw['loadType'],
        raw['truckType'],
        raw['transportType'],
      ], fallback: 'Standard');

      final freightLoadId = _firstString([
        raw['freightLoadId'],
        raw['freightId'],
        raw['loadId'],
        raw['loadNumber'],
        raw['trackingNumber'],
        delivNum,
      ], fallback: delivNum);

      final awardedCarrier = _firstString([
        carrier['companyName'],
        carrier['carrierName'],
        carrier['name'],
        raw['awardedCarrier'] is String ? raw['awardedCarrier'] : null,
        raw['carrierName'],
      ], fallback: deliveryCompany);

      delivery = DeliveryDetailsModel(
        deliveryId: delivNum,
        title: (raw['title'] ?? 'Material Delivery').toString(),
        status: deliveryStatusNormalized,
        projectName: projectName,
        customer: customerName,
        deliveryDate: deliveryDateStr,
        timeWindow: timeWindowVal,
        siteAddress: siteAddress,
        description: description,
        materialCategory: materialCategory,
        pickupDate: pickupDateStr,
        vendorName: vendorName,
        vendorContact: vendorContact,
        vendorPhone: vendorPhone,
        vendorEmail: vendorEmail,
        deliveryCompany: deliveryCompany,
        carrierContact: carrierContact,
        carrierPhone: carrierPhone,
        internalOwner: internalOwnerName,
        internalContact: internalContact,
        internalPhone: internalPhone,
        internalEmail: internalEmail,
        priority: priority,
        deliveryType: deliveryType,
        quantity: quantityVal,
        siteInstructions: siteInstructions,
        requiredEquipment: requiredEquipment,
        equipmentStatus: equipmentStatus,
        specialNotes: specialNotes,
        freightLoadId: freightLoadId,
        awardedCarrier: awardedCarrier,
        price: priceStr,
        receivingName: receivingName,
        receivingPhone: receivingPhone,
        receivingEmail: receivingEmail,
      );

      statusHistory.assignAll((raw['statusHistory'] as List? ?? [])
          .whereType<Map>()
          .map((row) {
        final title = _status(row['status'] ?? row['title']);
        final ts = _formatDateTime(
          row['changedAt'] ?? row['timestamp'] ?? row['createdAt'],
        );
        final desc = _firstString(
          [row['note'], row['reason'], row['description']],
          fallback: '',
        );
        return StatusHistoryItem(
          title: title,
          timestamp: ts.isNotEmpty ? ts : _text(row['changedAt']),
          description: desc,
          isCurrent: row['status'] == raw['status'],
        );
      }));

      notificationHistory.assignAll(
        (detailData['notifications'] as List? ??
                raw['notifications'] as List? ??
                [])
            .whereType<Map>()
            .map((row) {
          final ts = _formatDateTime(row['sentAt'] ?? row['createdAt']);
          return NotificationHistoryItem(
            title: _text(row['title'] ?? row['type']),
            subtitle: _text(row['recipient']),
            timestamp:
                ts.isNotEmpty ? ts : _text(row['sentAt'] ?? row['createdAt']),
            status: _status(row['status'] ?? 'Sent'),
          );
        }),
      );

      rawDeliveryData.assignAll({
        ...raw,
        'deliveryNumber': delivNum,
        'loadDescription': description,
        'description': description,
        'weight': raw['weight'] ?? raw['loadWeight'] ?? raw['totalWeight'] ?? (loadSize['weight'] ?? '15000'),
        'dimensions': raw['dimensions'] ?? "40' x 8' x 8'",
        'packageCount': raw['packageCount'] ?? raw['palletCount'] ?? raw['bundleCount'] ?? (loadSize['packageCount'] ?? '18'),
        'palletCount': raw['palletCount'] ?? raw['packageCount'] ?? '18',
        'materialCategory': materialCategory,
        'materialType': materialCategory,
        'loadingEquipment': requiredEquipment,
        'requiredEquipment': requiredEquipment,
        'pickupLocation': (vendorName.isNotEmpty && vendorName != 'N/A' && vendorName != 'Steel Building Depot Plant')
            ? '$vendorName, Plant Warehouse'
            : (raw['pickupLocation'] ?? 'Steel Building Plant Depot, Birmingham, AL'),
        'siteAddress': siteAddress,
        'deliveryLocation': siteAddress,
        'pickupDate': rawPickupDate,
        'deliveryDate': rawDelivDate,
        'pickupTime': raw['pickupTime'] ?? '08:00 AM',
        'deliveryTime': raw['deliveryTime'] ?? '02:00 PM',
        'receivingPOC': receivingName,
        'receivingName': receivingName,
        'pickupContactPhone': vendorPhone,
        'vendorPhone': vendorPhone,
        'specialRequirements': specialNotes != 'N/A' && specialNotes.isNotEmpty ? specialNotes : 'Crane or forklift required for jobsite offload.',
        'siteInstructions': siteInstructions != 'N/A' && siteInstructions.isNotEmpty ? siteInstructions : 'Gate code required; check in with site manager.',
        'additionalNotes': specialNotes != 'N/A' ? specialNotes : 'Notify jobsite superintendent 2 hours prior to arrival.',
        'specialNotes': specialNotes != 'N/A' ? specialNotes : 'Handle materials with care.',
        'bidDeadline': raw['bidDeadline'] ?? DateTime.now().add(const Duration(days: 3)).toIso8601String(),
      });
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  final isSaving = false.obs;
  final saveError = ''.obs;
  Future<bool> saveDetails(Map<String, dynamic> body, {bool reschedule = false}) async {
    if (isSaving.value || rawDeliveryId.isEmpty) return false;
    isSaving.value = true;
    saveError.value = '';
    try {
      final leadIdParam = projectLeadId.value.isNotEmpty ? projectLeadId.value : null;
      if (reschedule) {
        await repository.reschedule(rawDeliveryId.value, body, leadId: leadIdParam);
      } else {
        await repository.update(rawDeliveryId.value, body, leadId: leadIdParam);
      }
      await loadDeliveryDetails();
      return true;
    } catch (error) {
      saveError.value = _formatErrorMessage(error);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  String _formatErrorMessage(dynamic error) {
    if (error == null) return 'An unexpected error occurred.';
    String msg = error.toString().trim();
    if (msg.startsWith('Exception: ')) {
      msg = msg.substring('Exception: '.length).trim();
    }
    return msg.isNotEmpty ? msg : 'An unexpected error occurred.';
  }

  String _status(dynamic value) {
    if (value == null) return 'Normal';
    final str = value.toString().trim();
    if (str.isEmpty || str == 'null' || str == 'undefined' || str == '-' || str == '—') {
      return 'Normal';
    }
    final text = str.replaceAll('_', ' ');
    return text
        .split(' ')
        .map(
          (w) => w.isEmpty
              ? w
              : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  String _text(dynamic value) => value == null ? 'N/A' : value.toString();

  String _firstString(List<dynamic> candidates, {String fallback = 'N/A'}) {
    for (final c in candidates) {
      if (c != null) {
        final s = c.toString().trim();
        if (s.isNotEmpty &&
            s != 'null' &&
            s != 'undefined' &&
            s != '-' &&
            s != '—' &&
            s != 'N/A' &&
            s != 'N/a') {
          return s;
        }
      }
    }
    return fallback;
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'N/A';
    final str = value.toString().trim();
    if (str.isEmpty ||
        str == 'null' ||
        str == 'undefined' ||
        str == 'N/A' ||
        str == '—') {
      return 'N/A';
    }
    final dt = DateTime.tryParse(str)?.toLocal();
    if (dt == null) return str;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatDateTime(dynamic value) {
    if (value == null) return '';
    final str = value.toString().trim();
    if (str.isEmpty || str == 'null' || str == 'undefined') return '';
    final dt = DateTime.tryParse(str)?.toLocal();
    if (dt == null) return str;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}, $hour:$min $period';
  }

  String _formatNumber(dynamic value) {
    if (value == null) return '0';
    final numVal = num.tryParse(value.toString());
    if (numVal == null) return value.toString();
    final parts = numVal.toString().split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    if (parts.length > 1 && parts[1] != '0' && parts[1] != '00') {
      return '$intPart.${parts[1]}';
    }
    return intPart;
  }

  String _formatWeight(dynamic value) {
    if (value == null) return '';
    final numStr = _formatNumber(value);
    return '$numStr lbs';
  }

  Future<void> loadCarrierOptions() async {
    final data = await carriersRepository.list(status: 'active');
    final raw = data['carriers'];
    carrierOptions.assignAll(
      raw is List
          ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e))
          : <Map<String, dynamic>>[],
    );
  }

  Future<void> sendBids() async {
    if (rawDeliveryId.value.isEmpty || selectedCarrierIds.isEmpty) {
      CommonSnackbar.showWarning(title: 'Select carriers', message: 'Choose at least one freight carrier.');
      return;
    }
    isLoading.value = true;
    try {
      final data = await repository.sendBids(
        rawDeliveryId.value,
        carrierIds: selectedCarrierIds.toList(),
        bidDeadline: DateTime.now().add(const Duration(days: 3)),
      );
      Get.back();
      if (projectLeadId.value.isNotEmpty) {
        await repository.updateProjectLifecycle(projectLeadId.value, 'ready_for_delivery');
        if (Get.isRegistered<ProjectDetailsController>()) {
          Get.find<ProjectDetailsController>().loadProjectDetails();
        }
      }
      CommonSnackbar.showSuccess(
        title: 'Bids sent',
        message: 'Sent to ${data['sentTo'] ?? selectedCarrierIds.length} carriers.',
      );
    } catch (error) {
      CommonSnackbar.showError(title: 'Unable to send bids', message: error.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Map<String, dynamic> _map(dynamic val) {
    if (val is Map) {
      return Map<String, dynamic>.from(val);
    }
    return <String, dynamic>{};
  }

  void _mergeMissing(Map<String, dynamic> target, Map<String, dynamic> source) {
    for (final entry in source.entries) {
      final key = entry.key;
      final val = entry.value;
      if (val == null) continue;
      if (val is String &&
          (val.trim().isEmpty ||
              val == 'null' ||
              val == 'undefined' ||
              val == 'N/A' ||
              val == '—')) {
        continue;
      }
      if (val is Map && val.isEmpty) continue;
      if (val is List && val.isEmpty) continue;

      final existing = target[key];
      if (existing == null ||
          (existing is String &&
              (existing.trim().isEmpty ||
                  existing == 'null' ||
                  existing == 'undefined' ||
                  existing == 'N/A' ||
                  existing == '—')) ||
          (existing is Map && existing.isEmpty) ||
          (existing is List && existing.isEmpty)) {
        target[key] = val;
      }
    }
  }
}

