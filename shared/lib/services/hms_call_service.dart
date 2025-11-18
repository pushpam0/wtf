import 'dart:convert';
import 'package:http/http.dart' as http;

class HmsCallApi {
  final String baseUrl; // e.g., http://localhost:4000
  const HmsCallApi(this.baseUrl);

  Future<List<Map<String, dynamic>>> fetchRequests({String? userId}) async {
    final uri = Uri.parse(
      '$baseUrl/requests',
    ).replace(queryParameters: userId != null ? {'userId': userId} : null);
    final r = await http.get(uri);
    if (r.statusCode != 200) {
      throw Exception('Requests error: ${r.statusCode} ${r.body}');
    }
    final data = json.decode(r.body);
    if (data is List) {
      return data.cast<Map<String, dynamic>>();
    }
    return <Map<String, dynamic>>[];
  }

  Future<String> fetchToken({
    required String userId,
    required String role,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/token',
    ).replace(queryParameters: {'userId': userId, 'role': role});
    final r = await http.get(uri);
    if (r.statusCode != 200) {
      throw Exception('Token error: ${r.statusCode} ${r.body}');
    }
    final map = json.decode(r.body) as Map<String, dynamic>;
    final token = map['token'] as String? ?? map['auth_token'] as String?;
    if (token == null) throw Exception('Malformed token response');
    return token;
  }

  Future<Map<String, dynamic>> createOrGetRoom({
    required String callRequestId,
  }) async {
    final uri = Uri.parse('$baseUrl/room');
    final r = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'callRequestId': callRequestId}),
    );
    if (r.statusCode != 200) {
      throw Exception('Room error: ${r.statusCode} ${r.body}');
    }
    return json.decode(r.body) as Map<String, dynamic>;
  }
}
