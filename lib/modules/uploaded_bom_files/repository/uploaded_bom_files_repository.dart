import '../../../app/network/api_client.dart';
import '../../../app/network/api_endpoints.dart';

class UploadedBomFilesRepository {
  final ApiClient apiClient;

  UploadedBomFilesRepository({required this.apiClient});

  Future<Map<String, dynamic>> fetchStats() async {
    final response = await apiClient.get(ApiEndpoints.plantBomStats);
    return _dataMap(response.data);
  }

  Future<Map<String, dynamic>> fetchProjects({
    required int page,
    required int limit,
    String search = '',
    String? sort,
    String? filter,
  }) async {
    final query = {
      'page': page,
      'limit': limit,
      if (search.trim().isNotEmpty) 'search': search.trim(),
    };

    if (sort != null && sort.isNotEmpty) {
      // Map frontend 'Latest'/'Oldest' to backend 'desc'/'asc' if needed
      // Most standard convention is createdAt=desc for latest.
      query['sort'] = sort.toLowerCase() == 'latest' ? 'desc' : 'asc';
    }

    if (filter != null &&
        filter != 'Filter All Projects' &&
        filter.isNotEmpty) {
      query['project'] =
          filter; // Using 'project' or 'projectName' depending on API
    }

    final response = await apiClient.get(
      ApiEndpoints.plantBomProjects,
      queryParameters: query,
    );
    return _dataMap(response.data);
  }

  Future<List<String>> fetchAllProjectNames() async {
    final names = <String>{};
    try {
      final response = await apiClient.get(
        ApiEndpoints.plantBomProjects,
        queryParameters: {'page': 1, 'limit': 200},
      );
      if (response.data is Map && response.data['data'] is Map) {
        final data = Map<String, dynamic>.from(response.data['data'] as Map);
        final projects = data['projects'] as List? ?? [];
        for (final raw in projects) {
          if (raw is Map) {
            final pName = (raw['projectName'] ??
                    raw['projectSnapshot']?['projectName'] ??
                    raw['projectSnapshot']?['name'] ??
                    raw['lead']?['projectName'] ??
                    '')
                .toString()
                .trim();
            if (pName.isNotEmpty) {
              names.add(pName);
            }
          }
        }
      }
    } catch (_) {}

    try {
      final plantProjRes = await apiClient.get(
        ApiEndpoints.plantProjects,
        queryParameters: {'page': 1, 'limit': 200},
      );
      if (plantProjRes.data != null && plantProjRes.data['success'] == true) {
        final pData = plantProjRes.data['data'] as Map?;
        final list = (pData?['projects'] ?? pData?['leads']) as List? ?? [];
        for (final raw in list) {
          if (raw is Map) {
            final name = (raw['projectName'] ?? raw['name'] ?? '').toString().trim();
            if (name.isNotEmpty) {
              names.add(name);
            }
          }
        }
      }
    } catch (_) {}

    final sorted = names.toList()..sort();
    return sorted;
  }

  Map<String, dynamic> _dataMap(dynamic response) {
    if (response is Map &&
        response['success'] == true &&
        response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw Exception(
      response is Map
          ? response['message'] ?? 'Invalid BOM response.'
          : 'Invalid BOM response.',
    );
  }
}
