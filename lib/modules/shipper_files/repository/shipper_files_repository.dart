import '../../../app/network/api_client.dart';
import '../../../app/network/api_endpoints.dart';

class ShipperFilesRepository {
  final ApiClient apiClient;

  ShipperFilesRepository({required this.apiClient});

  Future<Map<String, dynamic>> fetchStats() =>
      _get(ApiEndpoints.plantShipperFilesStats);

  Future<Map<String, dynamic>> fetchProjects({
    int page = 1,
    int limit = 10,
    String search = '',
    String? status,
  }) async {
    final query = {
      'page': page,
      'limit': limit,
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null && status != 'Select Status' && status.isNotEmpty)
        'status': status.toLowerCase(),
    };

    try {
      final res = await _get(ApiEndpoints.plantShipperProjects, query: query);
      final rawList = res['projects'] ??
          res['leads'] ??
          res['items'] ??
          res['docs'] ??
          res['data'] ??
          res['records'];
      if (rawList is List && rawList.isNotEmpty) {
        return res;
      }

      // If empty and status filter was passed, try without status filter
      if (status != null && status != 'Select Status' && status.isNotEmpty) {
        final queryNoStatus = {
          'page': page,
          'limit': limit,
          if (search.trim().isNotEmpty) 'search': search.trim(),
        };
        final resNoStatus = await _get(
          ApiEndpoints.plantShipperProjects,
          query: queryNoStatus,
        );
        final rawNoStatus = resNoStatus['projects'] ??
            resNoStatus['leads'] ??
            resNoStatus['items'] ??
            resNoStatus['docs'] ??
            resNoStatus['data'];
        if (rawNoStatus is List && rawNoStatus.isNotEmpty) {
          return resNoStatus;
        }
      }

      // If plantShipperProjects returned empty, check fallback project endpoints (e.g. plantBomProjects)
      final fallbackRes = await _get(
        ApiEndpoints.plantBomProjects,
        query: {
          'page': page,
          'limit': limit,
          if (search.trim().isNotEmpty) 'search': search.trim(),
        },
      );
      final fallbackList = fallbackRes['projects'] ??
          fallbackRes['leads'] ??
          fallbackRes['items'] ??
          fallbackRes['docs'] ??
          fallbackRes['data'];
      if (fallbackList is List && fallbackList.isNotEmpty) {
        return fallbackRes;
      }

      return res;
    } catch (_) {
      try {
        return await _get(
          ApiEndpoints.plantBomProjects,
          query: {
            'page': page,
            'limit': limit,
            if (search.trim().isNotEmpty) 'search': search.trim(),
          },
        );
      } catch (e) {
        return _get(ApiEndpoints.plantShipperProjects, query: query);
      }
    }
  }

  Future<Map<String, dynamic>> fetchProjectRequests(String leadId) =>
      _get(ApiEndpoints.plantProjectShipperRequests(leadId));

  Future<Map<String, dynamic>> _get(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final response = await apiClient.get(path, queryParameters: query);
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw Exception(body['message'] ?? 'Unable to load shipper files.');
    }
    if (body is Map) {
      final data = body['data'];
      Map<String, dynamic> result = {};
      if (data is Map) {
        result = Map<String, dynamic>.from(data);
      } else if (data is List) {
        result = <String, dynamic>{
          'requests': data,
          'projects': data,
          'items': data,
          'leads': data,
        };
      } else {
        result = Map<String, dynamic>.from(body);
      }
      if (body.containsKey('total') && !result.containsKey('total')) {
        result['total'] = body['total'];
      }
      if (body.containsKey('projects') && !result.containsKey('projects')) {
        result['projects'] = body['projects'];
      }
      if (body.containsKey('leads') && !result.containsKey('leads')) {
        result['leads'] = body['leads'];
      }
      return result;
    }
    if (body is List) {
      return <String, dynamic>{
        'requests': body,
        'projects': body,
        'items': body,
        'leads': body,
        'total': body.length,
      };
    }
    return <String, dynamic>{};
  }
}
