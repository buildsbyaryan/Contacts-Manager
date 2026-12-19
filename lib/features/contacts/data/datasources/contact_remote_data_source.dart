import 'dart:convert';
import 'package:http/http.dart' as http;

class ContactRemoteDataSource {
  final http.Client client;

  ContactRemoteDataSource({required this.client});

  static const String baseUrl = 'https://dummyjson.com/users';

  Future<List<Map<String, dynamic>>> fetchContacts({
    int limit = 20,
    int skip = 0,
  }) async {
    final uri = Uri.parse(
      baseUrl,
    ).replace(queryParameters: {'limit': '$limit', 'skip': '$skip'});

    final response = await client.get(uri).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch contacts');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    final users = data['users'] as List;

    return users.map((user) => Map<String, dynamic>.from(user)).toList();
  }

  Future<List<Map<String, dynamic>>> searchContacts(String query) async {
    final uri = Uri.parse(
      '$baseUrl/search',
    ).replace(queryParameters: {'q': query});

    final response = await client.get(uri).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Failed to search contacts');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    final users = data['users'] as List;

    return users.map((user) => Map<String, dynamic>.from(user)).toList();
  }

  Future<Map<String, dynamic>> createContact(
    Map<String, dynamic> payload,
  ) async {
    final response = await client
        .post(
          Uri.parse(baseUrl).replace(path: '/users/add'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'firstName': payload['first_name'],
            'lastName': payload['last_name'],
            'email': payload['email'],
            'phone': payload['phone'],
            'image': payload['image'],
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Create failed: ${response.statusCode}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<void> updateContact(int serverId, Map<String, dynamic> payload) async {
    final response = await client
        .put(
          Uri.parse('$baseUrl/$serverId'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'firstName': payload['first_name'],
            'lastName': payload['last_name'],
            'email': payload['email'],
            'phone': payload['phone'],
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Update failed: ${response.statusCode}');
    }
  }

  Future<void> deleteContact(int serverId) async {
    final response = await client
        .delete(Uri.parse('$baseUrl/$serverId'))
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Delete failed: ${response.statusCode}');
    }
  }
}
