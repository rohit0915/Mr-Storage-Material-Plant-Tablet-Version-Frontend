import 'package:get/get.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../model/freight_carrier_master_model.dart';
import '../repository/freight_carriers_repository.dart';

class CarrierDetailsController extends GetxController {
  final FreightCarriersRepository repository;
  CarrierDetailsController({required this.repository});

  final RxBool isLoading = false.obs;
  final Rx<FreightCarrierMasterModel?> carrierDetails = Rx<FreightCarrierMasterModel?>(null);
  
  final RxList<dynamic> assignedProjects = <dynamic>[].obs;
  final RxList<dynamic> freightHistory = <dynamic>[].obs;
  final RxList<dynamic> complianceDocs = <dynamic>[].obs;
  
  // Note details
  final RxString notes = ''.obs;

  @override
  void onInit() {
    super.onInit();
    final id = Get.parameters['id'];
    if (id != null && id.isNotEmpty) {
      loadCarrierDetails(id);
    }
  }

  Future<void> loadCarrierDetails(String id) async {
    isLoading.value = true;
    try {
      final response = await repository.detail(id);
      
      // Parse carrier details
      carrierDetails.value = _mapCarrier(response);
      
      // Additional lists if present in API
      if (response['assignedProjects'] != null) {
        assignedProjects.assignAll(response['assignedProjects'] as List);
      }
      if (response['freightHistory'] != null) {
        freightHistory.assignAll(response['freightHistory'] as List);
      }
      if (response['complianceDocuments'] != null) {
        complianceDocs.assignAll(response['complianceDocuments'] as List);
      }
      
      if (response['notes'] != null) {
        notes.value = response['notes'].toString();
      }
      
    } catch (e) {
      CommonSnackbar.showError(title: 'Error', message: 'Failed to load carrier details: $e');
    } finally {
      isLoading.value = false;
    }
  }

  FreightCarrierMasterModel _mapCarrier(Map item) {
    final stats = _map(item['stats']);
    final fleet = _map(item['fleetCapacity']);
    final totalBids = _int(item['totalBids'] ?? stats['totalBids']);
    final awarded = _int(item['awardedBidCount'] ?? item['awardedCount'] ?? stats['awardedBids']);
    final winRate =
        item['bidWinRate'] ?? item['winRate'] ??
        stats['winRate'] ??
        (totalBids == 0 ? 0 : (awarded * 100 / totalBids));
    final equipment = item['equipmentTypes'] ?? item['equipmentType'];
    return FreightCarrierMasterModel(
      id: (item['_id'] ?? item['id'] ?? '').toString(),
      name:
          (item['carrierName'] ??
                  item['companyName'] ??
                  item['name'] ??
                  'Carrier')
              .toString(),
      carrierId:
          (item['carrierCode'] ?? item['code'] ?? item['carrierId'] ?? '')
              .toString(),
      contact: (item['contactName'] ?? item['primaryContact'] ?? '').toString(),
      email: (item['email'] ?? '').toString(),
      phone: (item['phone'] ?? item['phoneNumber'] ?? '').toString(),
      activeBids: _int(item['activeBids'] ?? stats['activeBids']),
      totalBids: totalBids,
      awardedCount: awarded,
      winRate: '${_number(winRate)}% win rate',
      avgBid: _money(item['avgBid'] ?? stats['averageBid'] ?? stats['avgBid']),
      respondsTime: (item['responseTime'] ?? stats['responseTime'] ?? '')
          .toString(),
      status: _title(item['status'] ?? 'active'),
      serviceType: (item['serviceType'] ?? '').toString(),
      serviceArea: _listText(item['serviceArea']),
      equipmentType: equipment is List
          ? equipment.map((e) => e.toString()).join(', ')
          : (equipment ?? fleet['equipmentType'] ?? '').toString(),
    );
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
  int _int(dynamic value) => int.tryParse((value ?? 0).toString()) ?? 0;
  String _number(dynamic value) {
    final number = double.tryParse((value ?? 0).toString()) ?? 0;
    return number == number.roundToDouble()
        ? number.toInt().toString()
        : number.toStringAsFixed(1);
  }

  String _money(dynamic value) {
    final number = double.tryParse((value ?? 0).toString()) ?? 0;
    return '\$${number.toStringAsFixed(0)}';
  }

  String _title(dynamic value) => (value ?? '')
      .toString()
      .replaceAll('_', ' ')
      .split(' ')
      .where((e) => e.isNotEmpty)
      .map((e) => '${e[0].toUpperCase()}${e.substring(1)}')
      .join(' ');
  String _listText(dynamic value) => value is List
      ? value.map((e) => e.toString()).join(', ')
      : (value ?? '').toString();
}
