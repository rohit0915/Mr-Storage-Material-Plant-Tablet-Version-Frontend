import 'package:dio/dio.dart';
import '../../../app/network/api_client.dart';
import '../../../app/network/api_endpoints.dart';

class DeliveryDetailsRepository {
  final ApiClient apiClient;
  DeliveryDetailsRepository({required this.apiClient});
  Future<Map<String, dynamic>> fetchProjectDeliveries(String leadId) =>
      _get(ApiEndpoints.plantProjectDeliveries(leadId));

  Future<Map<String, dynamic>> fetchProjectDetail(String leadId) =>
      _get(ApiEndpoints.plantProjectDetail(leadId));

  Future<Map<String, dynamic>> fetchAllDeliveries() async {
    final res = await _get(ApiEndpoints.plantAllDeliveries);
    if (res.isNotEmpty) return res;
    return await _get('plant/deliveries');
  }

  Future<List<Map<String, dynamic>>> fetchProjects() async {
    final res = await _get(ApiEndpoints.plantBomProjects);
    final projects = res['projects'] ?? res['data'] ?? res['items'];
    if (projects is List) {
      return projects
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final fallback = await _get(ApiEndpoints.plantShipperProjects);
    final fList = fallback['projects'] ?? fallback['data'] ?? fallback['items'];
    if (fList is List) {
      return fList
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> fetchDetail(String id) async {
    final merged = <String, dynamic>{};

    // 1. Fetch from specific delivery detail endpoint
    final detail = await _get(ApiEndpoints.plantDeliveryDetail(id));
    if (detail.isNotEmpty) {
      merged.addAll(detail);
    }

    // 2. Fetch from direct delivery endpoint plant/deliveries/$id
    final direct = await _get('plant/deliveries/$id');
    if (direct.isNotEmpty) {
      _mergeMaps(merged, direct);
    }

    // 3. Fallback to freight endpoint if still missing or sparse
    if (merged.isEmpty || (merged['delivery'] is Map && (merged['delivery'] as Map).length <= 4)) {
      final freight = await _get('plant/deliveries/freight/$id');
      if (freight.isNotEmpty) {
        _mergeMaps(merged, freight);
      }
    }

    return merged;
  }

  void _mergeMaps(Map<String, dynamic> target, Map<String, dynamic> source) {
    for (final entry in source.entries) {
      final key = entry.key;
      final value = entry.value;
      if (value == null) continue;

      if (!target.containsKey(key) || target[key] == null) {
        target[key] = value;
      } else if (value is Map && target[key] is Map) {
        final subTarget = Map<String, dynamic>.from(target[key] as Map);
        for (final sub in value.entries) {
          if (!subTarget.containsKey(sub.key) || subTarget[sub.key] == null) {
            subTarget[sub.key] = sub.value;
          }
        }
        target[key] = subTarget;
      }
    }
  }

  Future<Map<String, dynamic>> sendBids(
    String deliveryId, {
    required List<String> carrierIds,
    required DateTime bidDeadline,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.plantDeliverySendBids(deliveryId),
      data: {
        'carrierIds': carrierIds,
        'bidDeadline': bidDeadline.toUtc().toIso8601String(),
      },
    );
    final body = response.data;
    if (body is Map && body['success'] == true && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    throw Exception(body is Map ? body['message'] : 'Unable to send bids.');
  }

  Future<void> updateProjectLifecycle(String leadId, String lifecycleStatus) async {
    try {
      await apiClient.put(
        ApiEndpoints.plantProjectLifecycle(leadId),
        data: {'lifecycleStatus': lifecycleStatus},
      );
    } catch (_) {}
  }

  Future<void> update(String id, Map<String, dynamic> body, {String? leadId}) async {
    dynamic lastError;
    final endpoints = <String>[
      if (id.isNotEmpty) 'plant/deliveries/$id',
      if (id.isNotEmpty) 'plant/deliveries/$id/update',
      if (id.isNotEmpty) 'plant/deliveries/$id/edit',
      if (leadId != null && leadId.isNotEmpty && leadId != id) 'plant/deliveries/project/$leadId',
      if (id.isNotEmpty) 'plant/deliveries/project/$id',
    ];
    for (final path in endpoints) {
      try {
        final response = await apiClient.put(path, data: body);
        if (_isSuccess(response.data)) return;
      } catch (e) {
        lastError = e;
        try {
          final response = await apiClient.patch(path, data: body);
          if (_isSuccess(response.data)) return;
        } catch (e2) {
          lastError = e2;
        }
      }
    }
    _requireSuccess(lastError ?? {'success': false, 'message': 'Delivery update failed.'});
  }

  Future<void> reschedule(String id, Map<String, dynamic> body, {String? leadId}) async {
    dynamic lastError;
    final endpoints = <String>[
      if (id.isNotEmpty) 'plant/deliveries/$id',
      if (id.isNotEmpty) 'plant/deliveries/$id/reschedule',
      if (leadId != null && leadId.isNotEmpty && leadId != id) 'plant/deliveries/project/$leadId',
      if (id.isNotEmpty) 'plant/deliveries/project/$id',
    ];
    for (final path in endpoints) {
      try {
        final response = await apiClient.put(path, data: body);
        if (_isSuccess(response.data)) return;
      } catch (e) {
        lastError = e;
        try {
          final response = await apiClient.patch(path, data: body);
          if (_isSuccess(response.data)) return;
        } catch (e2) {
          lastError = e2;
          try {
            final response = await apiClient.post(path, data: body);
            if (_isSuccess(response.data)) return;
          } catch (e3) {
            lastError = e3;
          }
        }
      }
    }
    _requireSuccess(lastError ?? {'success': false, 'message': 'Delivery reschedule failed.'});
  }

  Future<void> updateStatus(String id, String status) async {
    final response = await apiClient.patch('plant/deliveries/$id/status', data: {'status': status});
    _requireSuccess(response.data);
  }

  bool _isSuccess(dynamic body) {
    if (body is Map) {
      if (body['success'] == true || body['status'] == 'success' || body['status'] == 200) return true;
      if (body['data'] != null && body['error'] == null) return true;
    }
    return false;
  }

  void _requireSuccess(dynamic body) {
    if (body is Exception) {
      if (body is DioException && body.response?.data is Map) {
        final resMap = body.response!.data as Map;
        final msg = resMap['message'] ?? resMap['error'];
        if (msg != null && msg.toString().trim().isNotEmpty) {
          throw Exception(msg.toString().trim());
        }
      }
      throw body;
    }
    if (!_isSuccess(body)) {
      throw Exception(body is Map ? body['message'] ?? 'Delivery update failed.' : 'Invalid delivery response.');
    }
  }

  Future<Map<String, dynamic>> _get(String path) async {
    try {
      final response = await apiClient.get(path);
      final body = response.data;
      if (body is Map) {
        final mapBody = Map<String, dynamic>.from(body);
        final dataField = mapBody['data'];
        if (dataField is Map) {
          return Map<String, dynamic>.from(dataField);
        } else if (dataField is List) {
          return {'deliveries': dataField, 'projects': dataField, ...mapBody};
        }
        return mapBody;
      } else if (body is List) {
        return {'deliveries': body, 'projects': body, 'items': body};
      }
    } catch (_) {}
    return {};
  }
}
