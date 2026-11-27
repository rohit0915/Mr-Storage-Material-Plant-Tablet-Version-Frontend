import '../../../app/network/api_client.dart';
import '../../../app/network/api_endpoints.dart';
import '../../../app/utils/app_logger.dart';
import '../model/additional_material_request_model.dart';

class AdditionalMaterialRequestRepository {
  final ApiClient apiClient;

  AdditionalMaterialRequestRepository({required this.apiClient});

  /// Fetch additional material requests for a specific project
  /// Endpoint: GET /api/plant/projects/{leadId}/additional-material-requests?page=1&limit=20
  Future<({List<AdditionalMaterialRequestModel> requests, int total, int page, int limit})>
      fetchAdditionalMaterialRequests({
    required String leadId,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await apiClient.get(
        ApiEndpoints.plantAdditionalMaterialRequests(leadId),
        queryParameters: {
          'page': page,
          'limit': limit,
        },
      );

      if (response.data != null && response.data['success'] == true) {
        final data = response.data['data'];
        final list = <AdditionalMaterialRequestModel>[];
        int total = 0;
        int resPage = page;
        int resLimit = limit;

        if (data is Map) {
          total = int.tryParse('${data['total'] ?? 0}') ?? 0;
          resPage = int.tryParse('${data['page'] ?? page}') ?? page;
          resLimit = int.tryParse('${data['limit'] ?? limit}') ?? limit;

          final rawList = data['additionalMaterialRequests'] ?? data['materialRequests'];
          if (rawList is List) {
            for (final item in rawList) {
              if (item is Map) {
                list.add(AdditionalMaterialRequestModel.fromJson(
                    Map<String, dynamic>.from(item)));
              }
            }
          }
        }

        return (requests: list, total: total, page: resPage, limit: resLimit);
      }
    } catch (e) {
      AppLogger.error('Failed to fetch additional material requests: $e');
      rethrow;
    }

    return (requests: <AdditionalMaterialRequestModel>[], total: 0, page: page, limit: limit);
  }

  /// Fetch mismatch orders for a specific project
  /// Endpoint: GET /api/plant/projects/{leadId}/mismatch-orders?page=1&limit=20&status={status}
  Future<({List<MismatchOrderItemModel> orders, int total, int page, int limit})>
      fetchMismatchOrders({
    required String leadId,
    int page = 1,
    int limit = 20,
    String? status,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'limit': limit,
      };
      if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') {
        queryParams['status'] = status.toLowerCase();
      }

      final response = await apiClient.get(
        ApiEndpoints.plantMismatchOrders(leadId),
        queryParameters: queryParams,
      );

      if (response.data != null && response.data['success'] == true) {
        final data = response.data['data'];
        final list = <MismatchOrderItemModel>[];
        int total = 0;
        int resPage = page;
        int resLimit = limit;

        if (data is Map) {
          total = int.tryParse('${data['total'] ?? 0}') ?? 0;
          resPage = int.tryParse('${data['page'] ?? page}') ?? page;
          resLimit = int.tryParse('${data['limit'] ?? limit}') ?? limit;

          final rawList = data['mismatchOrders'];
          if (rawList is List) {
            for (final item in rawList) {
              if (item is Map) {
                list.add(MismatchOrderItemModel.fromJson(
                    Map<String, dynamic>.from(item)));
              }
            }
          }
        }

        return (orders: list, total: total, page: resPage, limit: resLimit);
      }
    } catch (e) {
      AppLogger.error('Failed to fetch mismatch orders: $e');
      rethrow;
    }

    return (orders: <MismatchOrderItemModel>[], total: 0, page: page, limit: limit);
  }

  /// Update mismatch order status
  /// Endpoint: PUT /api/plant/mismatch-orders/{mismatchId}/status
  Future<Map<String, dynamic>?> updateMismatchOrderStatus({
    required String mismatchId,
    required String status,
    String? actionNotes,
    String? deliveryDate,
    String? vendor,
    String? freight,
    String? notes,
  }) async {
    try {
      final payload = <String, dynamic>{
        'status': status,
        if (actionNotes != null && actionNotes.isNotEmpty)
          'actionNotes': actionNotes,
        if (deliveryDate != null && deliveryDate.isNotEmpty)
          'deliveryDate': deliveryDate,
        if (vendor != null && vendor.isNotEmpty) 'vendor': vendor,
        if (freight != null && freight.isNotEmpty) 'freight': freight,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      };

      dynamic response;
      try {
        response = await apiClient.put(
          ApiEndpoints.plantUpdateMismatchOrderStatus(mismatchId),
          data: payload,
        );
      } catch (e) {
        AppLogger.warning(
            'Plant endpoint failed, attempting admin route fallback: $e');
        response = await apiClient.put(
          'admin/${ApiEndpoints.plantUpdateMismatchOrderStatus(mismatchId)}',
          data: payload,
        );
      }

      if (response != null &&
          response.data != null &&
          response.data['success'] == true) {
        final data = response.data['data'];
        return data is Map ? Map<String, dynamic>.from(data) : {};
      }
      return null;
    } catch (e) {
      AppLogger.error('Failed to update mismatch order status: $e');
      rethrow;
    }
  }
}
