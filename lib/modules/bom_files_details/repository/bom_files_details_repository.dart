import '../../../app/network/api_client.dart';
import '../../../app/network/api_endpoints.dart';

class BomFilesDetailsRepository {
  final ApiClient apiClient;
  BomFilesDetailsRepository({required this.apiClient});

  Future<Map<String, dynamic>> fetchJob(
    String jobId, {
    required String filter,
    int page = 1,
    int limit = 50,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.plantBomDetails(jobId),
      queryParameters: {'filter': filter, 'page': page, 'limit': limit},
    );
    final data = _data(response.data);
    if (data.isEmpty) throw Exception('BOM details were not returned.');
    return data;
  }

  Future<void> updateItemPrice(String itemId, double cost) async {
    final response = await apiClient.put('plant/bom/items/$itemId/price', data: {'manualUnitCost': cost, 'saveToSMDT': false});
    if (response.data is! Map || response.data['success'] != true) {
      throw Exception(response.data is Map ? response.data['message'] ?? 'Unable to save item price.' : 'Invalid price response.');
    }
  }

  Future<void> confirmBuilding(String buildingId) async {
    final response = await apiClient.post(
      ApiEndpoints.plantConfirmBuildingBom(buildingId),
    );
    if (response.data is Map && response.data['success'] == false) {
      throw Exception(response.data['message'] ?? 'Unable to confirm BOM.');
    }
  }

  Future<void> updateProjectLifecycle(String leadId, String lifecycleStatus) async {
    try {
      await apiClient.put(
        ApiEndpoints.plantProjectLifecycle(leadId),
        data: {'lifecycleStatus': lifecycleStatus},
      );
    } catch (_) {}
  }

  Future<Map<String, dynamic>> fetchProjectDetail(String leadId) async {
    try {
      final response =
          await apiClient.get(ApiEndpoints.plantProjectDetail(leadId));
      return _data(response.data);
    } catch (_) {
      return {};
    }
  }

  Future<Map<String, dynamic>> fetch(String leadId) async {
    final responses = await Future.wait([
      apiClient.get(ApiEndpoints.plantConsolidatedBom(leadId)),
      apiClient.get(ApiEndpoints.plantProjectDetail(leadId)),
    ]);
    final consolidated = _data(responses[0].data);
    final projectDetail = _data(responses[1].data);

    return {
      'bomFiles': <String, dynamic>{},
      'consolidatedBom': consolidated,
      'projectDetail': projectDetail,
    };
  }

  Map<String, dynamic> _data(dynamic body) {
    if (body is Map) {
      final data = body['data'];
      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }
      if (data is List) {
        return <String, dynamic>{'items': data, 'itemsByCategory': {'ALL': data}};
      }
      if (body['success'] == true && body.containsKey('items')) {
        return Map<String, dynamic>.from(body);
      }
      return Map<String, dynamic>.from(body);
    }
    if (body is List) {
      return <String, dynamic>{'items': body, 'itemsByCategory': {'ALL': body}};
    }
    return <String, dynamic>{};
  }
}
