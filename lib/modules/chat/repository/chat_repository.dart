import '../../../app/network/api_client.dart';
import '../../../app/network/api_endpoints.dart';
import '../../../app/network/exceptions.dart';

class ChatRepository {
  final ApiClient api;
  ChatRepository(this.api);

  Future<dynamic> _get(String path, {Map<String, dynamic>? query}) async {
    final response = await api.get(path, queryParameters: query);
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ServerException(
        body['message']?.toString() ?? 'Unable to load chat.',
      );
    }
    return body is Map && body.containsKey('data') ? body['data'] : body;
  }

  List<Map<String, dynamic>> _list(dynamic data, String key) {
    final list = data is Map ? data[key] : data;
    if (list is! List || list.any((row) => row is! Map)) {
      throw ServerException('Invalid chat response. Please retry.');
    }
    return list.map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  // --- Customer Direct Chat (Plant <-> Customer) ---

  Future<List<Map<String, dynamic>>> customerDirectConversations({
    String search = '',
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'limit': limit,
      };
      if (search.isNotEmpty) query['search'] = search;
      final response = await api.get(
        ApiEndpoints.plantCustomerDirectChatConversations,
        queryParameters: query,
      );
      final body = response.data;
      if (body is Map && body['success'] == false) {
        throw ServerException(
          body['message']?.toString() ?? 'Unable to load customer conversations.',
        );
      }
      final data = body is Map && body.containsKey('data') ? body['data'] : body;
      final list = data is Map
          ? (data['conversations'] ?? data['items'] ?? data['list'])
          : data;
      if (list is List) {
        return list
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> customerDirectMessages(
    String customerId, {
    int page = 1,
    int limit = 50,
  }) async {
    final response = await api.get(
      ApiEndpoints.plantCustomerDirectChatMessages(customerId),
      queryParameters: {'page': page, 'limit': limit},
    );
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ServerException(
        body['message']?.toString() ?? 'Unable to load customer messages.',
      );
    }
    final data = body is Map && body.containsKey('data') ? body['data'] : body;
    final list = data is Map
        ? (data['messages'] ?? data['items'] ?? data['list'])
        : data;
    if (list is List) {
      return list
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> sendCustomerDirectMessage(
    String customerId,
    String content,
  ) async {
    final response = await api.post(
      ApiEndpoints.plantCustomerDirectChatMessages(customerId),
      data: {'content': content},
    );
    final body = response.data;
    if (body is Map && body['success'] == false) {
      throw ServerException(
        body['message']?.toString() ?? 'Unable to send message.',
      );
    }
    final data = body is Map && body.containsKey('data') ? body['data'] : body;
    if (data is Map) {
      final msg = data['message'] ?? data['data'] ?? data;
      if (msg is Map) return Map<String, dynamic>.from(msg);
    }
    return {'content': content};
  }

  // --- Internal Staff Team Chat (Groups & Staff Direct) ---

  Future<List<Map<String, dynamic>>> conversations() async =>
      _list(await _get('team-chat/conversations'), 'conversations');

  Future<List<Map<String, dynamic>>> users({String search = ''}) async =>
      _list(await _get('team-chat/users', query: {'search': search}), 'users');

  Future<List<Map<String, dynamic>>> messages(String id, bool group) async {
    final result = <Map<String, dynamic>>[];
    var page = 1;
    while (true) {
      final data = await _get(
        'team-chat/${group ? 'groups' : 'direct'}/${Uri.encodeComponent(id)}/messages',
        query: {'page': page, 'limit': 50},
      );
      final rows = _list(data, 'messages');
      result.addAll(rows);
      if (rows.isEmpty || data is! Map) break;
      final total = data['total'];
      final hasMore =
          data['hasMore'] == true || (total is num && result.length < total);
      if (!hasMore) break;
      page++;
    }
    return result;
  }

  Future<Map<String, dynamic>> group(String id) async {
    final data = await _get('team-chat/groups/${Uri.encodeComponent(id)}');
    final group = data is Map && data['group'] is Map ? data['group'] : data;
    if (group is! Map) throw ServerException('Invalid group response.');
    return Map<String, dynamic>.from(group);
  }
}
