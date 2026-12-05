import 'dart:convert';
import 'package:http/http.dart' as http;

/// 10.0.2.2 is your computer as seen from the Android emulator.
const baseUrl = String.fromEnvironment('API_URL',
    defaultValue: 'http://10.0.2.2:8080/api');

String? token;

Future<dynamic> call(String path, {Object? body, bool post = false}) async {
  final uri = Uri.parse('$baseUrl$path');
  final headers = {
    'Content-Type': 'application/json',
    if (token != null) 'X-Token': token!,
  };
  final res = post
      ? await http.post(uri, headers: headers, body: jsonEncode(body ?? {}))
      : await http.get(uri, headers: headers);
  final data = res.body.isEmpty ? null : jsonDecode(res.body);
  if (res.statusCode >= 400) {
    throw Exception(data?['message'] ?? 'Request failed');
  }
  return data;
}
