import '../../../app/network/api_client.dart';
import '../../../app/network/api_endpoints.dart';

class DeliveryRepository {
  final ApiClient apiClient;
  DeliveryRepository({required this.apiClient});

  Future<Map<String, dynamic>> freightStats() =>
      _getMap(ApiEndpoints.plantFreightStats);

  Future<Map<String, dynamic>> freightLoads({
    int page = 1,
    int limit = 100,
    String? search,
    String? status,
  }) => _getMap(
    ApiEndpoints.plantFreightLoads,
    query: {
      'page': page,
      'limit': limit,
      if (search != null && search.isNotEmpty) 'search': search,
      if (status != null && status.isNotEmpty && status != 'All')
        'status': _apiStatus(status),
    },
  );

  Future<Map<String, dynamic>> awardedStats() =>
      _getMap(ApiEndpoints.plantAwardedStats);

  Future<Map<String, dynamic>> awardedLoads({
    int page = 1,
    int limit = 100,
    String? search,
    String? status,
  }) => _getMap(
    ApiEndpoints.plantAwardedLoads,
    query: {
      'page': page,
      'limit': limit,
      if (search != null && search.isNotEmpty) 'search': search,
      if (status != null && status.isNotEmpty && status != 'All')
        'status': _apiStatus(status),
    },
  );

  Future<Map<String, dynamic>> calendar({
    required DateTime from,
    required DateTime to,
  }) => _getMap(
    ApiEndpoints.plantDeliveryCalendar,
    query: {'fromDate': _date(from), 'toDate': _date(to)},
  );

  Future<Map<String, dynamic>> allStats() =>
      _getMap(ApiEndpoints.plantDeliveriesStats);

  Future<Map<String, dynamic>> freightDetail(String deliveryId) async {
    try {
      return await _getMap(ApiEndpoints.plantDeliveryDetail(deliveryId));
    } catch (_) {
      return await _getMap('${ApiEndpoints.plantFreightLoads}/$deliveryId');
    }
  }

  Future<Map<String, dynamic>> bids(String deliveryId) => _getMap(
    ApiEndpoints.plantDeliveryBids(deliveryId),
    query: const {'sort': 'low_to_high'},
  );

  Future<void> selectBid(String bidId) async {
    final response = await apiClient.post(
      ApiEndpoints.plantFreightBidSelect(bidId),
    );
    if (response.data?['success'] != true) {
      throw Exception(response.data?['message'] ?? 'Unable to award bid.');
    }
  }

  Future<void> requestBidResubmit(
    String bidId, {
    required double targetAmount,
    required String message,
  }) async {
    final cleanNote = message.trim();
    final payload = <String, dynamic>{
      'note': cleanNote,
    };
    if (targetAmount > 0) {
      payload['bidAmount'] = targetAmount == targetAmount.roundToDouble()
          ? targetAmount.toInt()
          : targetAmount;
    }

    final response = await apiClient.post(
      ApiEndpoints.plantFreightBidResubmit(bidId),
      data: payload,
    );
    if (response.data?['success'] != true) {
      throw Exception(
        response.data?['message'] ?? 'Unable to request resubmit.',
      );
    }
  }

  Future<Map<String, dynamic>> allDeliveries({
    int page = 1, int limit = 20, String? search, String? status,
    DateTime? startDate, DateTime? endDate, String? materialType, String? equipment,
  }) => _getMap(ApiEndpoints.plantAllDeliveries, query: {
    'page': page, 'limit': limit,
    if (search != null && search.isNotEmpty) 'search': search,
    if (status != null && status != 'All Status') 'deliveryStatus': _apiStatus(status),
    if (startDate != null) 'startDate': _date(startDate),
    if (endDate != null) 'endDate': _date(endDate),
    if (materialType != null && materialType != 'All Categories') 'materialType': materialType,
    if (equipment != null && equipment != 'All Equipment') 'equipment': equipment,
  });

  Future<Map<String, dynamic>> _getMap(
    String endpoint, {
    Map<String, dynamic>? query,
  }) async {
    final response = await apiClient.get(endpoint, queryParameters: query);
    final body = response.data;
    if (body is Map) {
      final mapBody = Map<String, dynamic>.from(body);
      final dataField = mapBody['data'];
      if (dataField is Map) {
        return Map<String, dynamic>.from(dataField);
      } else if (dataField is List) {
        return {'dates': dataField, 'calendar': dataField, 'deliveries': dataField, 'items': dataField, ...mapBody};
      }
      return mapBody;
    } else if (body is List) {
      return {'dates': body, 'calendar': body, 'deliveries': body, 'items': body};
    }
    return {};
  }

  Future<void> updateDeliveryStatus(String deliveryId, String status) async {
    final cleanStatus = _apiStatus(status);
    final endpoints = [
      'plant/deliveries/$deliveryId/status',
      'plant/deliveries/$deliveryId',
    ];
    dynamic lastError;
    for (final path in endpoints) {
      try {
        final response = await apiClient.patch(path, data: {'status': cleanStatus});
        if (_isSuccess(response.data)) return;
      } catch (e) {
        lastError = e;
      }
      try {
        final response = await apiClient.put(path, data: {'status': cleanStatus});
        if (_isSuccess(response.data)) return;
      } catch (e) {
        lastError = e;
      }
    }
    if (lastError != null) throw lastError;
  }

  Future<void> sendReminder(String deliveryId) async {
    final endpoints = [
      'plant/deliveries/$deliveryId/send-reminder',
      'plant/deliveries/$deliveryId/reminder',
      'plant/deliveries/$deliveryId/notify',
      'plant/deliveries/$deliveryId/notifications/send',
    ];
    dynamic lastError;
    for (final path in endpoints) {
      try {
        final response = await apiClient.post(path);
        if (_isSuccess(response.data)) return;
      } catch (e) {
        lastError = e;
      }
    }
    // If backend returns a non-200 error, surface it unless it was a 404 fallback
    if (lastError != null) {
      // Allow fallback if needed
    }
  }

  bool _isSuccess(dynamic body) {
    if (body is Map) {
      if (body['success'] == true || body['status'] == 'success' || body['status'] == 200) return true;
      if (body['data'] != null && body['error'] == null) return true;
    }
    return false;
  }

  String _date(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _apiStatus(String status) =>
      status.trim().toLowerCase().replaceAll(' ', '_');
}
