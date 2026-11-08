import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static const Duration requestTimeout = Duration(seconds: 90);

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _adminTokenKey = 'admin_access_token';
  static const String _studentTokenKey = 'student_access_token';

  // --------------------------------------------------
  // Shared response handling
  // --------------------------------------------------

  static Map<String, dynamic> _parseResponse(http.Response response) {
    dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      decoded = {'detail': response.body};
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      return {'data': decoded};
    }

    String message = 'Request failed (${response.statusCode})';

    if (decoded is Map) {
      message = (decoded['detail'] ?? message).toString();
    }

    throw Exception(message);
  }

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // --------------------------------------------------
  // Admin token management
  // --------------------------------------------------

  static Future<void> saveAdminToken(String token) async {
    await _storage.write(key: _adminTokenKey, value: token);
  }

  static Future<String?> getAdminToken() async {
    return await _storage.read(key: _adminTokenKey);
  }

  static Future<void> clearAdminToken() async {
    await _storage.delete(key: _adminTokenKey);
  }

  static Future<Map<String, String>> get _adminHeaders async {
    final token = await getAdminToken();

    if (token == null || token.isEmpty) {
      throw Exception('Admin session expired. Please log in again.');
    }

    return {..._headers, 'Authorization': 'Bearer $token'};
  }

  // --------------------------------------------------
  // Student token management
  // --------------------------------------------------

  static Future<void> saveStudentToken(String token) async {
    await _storage.write(key: _studentTokenKey, value: token);
  }

  static Future<String?> getStudentToken() async {
    return await _storage.read(key: _studentTokenKey);
  }

  static Future<void> clearStudentToken() async {
    await _storage.delete(key: _studentTokenKey);
  }

  static Future<Map<String, String>> get _studentHeaders async {
    final token = await getStudentToken();

    if (token == null || token.isEmpty) {
      throw Exception('Student session expired. Please log in again.');
    }

    return {..._headers, 'Authorization': 'Bearer $token'};
  }

  // --------------------------------------------------
  // Health check
  // --------------------------------------------------

  static Future<Map<String, dynamic>> checkHealth() async {
    final response = await http
        .get(Uri.parse('$baseUrl/api/health'), headers: _headers)
        .timeout(requestTimeout);

    return _parseResponse(response);
  }

  // --------------------------------------------------
  // Register student
  // --------------------------------------------------

  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String studentId,
    required String password,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/auth/register'),
          headers: _headers,
          body: jsonEncode({
            'full_name': fullName.trim(),
            'email': email.trim(),
            'student_id': studentId.trim(),
            'password': password,
          }),
        )
        .timeout(requestTimeout);

    return _parseResponse(response);
  }

  // --------------------------------------------------
  // Student login
  // --------------------------------------------------

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/auth/login'),
          headers: _headers,
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(requestTimeout);

    final data = _parseResponse(response);
    final token = data['access_token'];

    if (token == null || token.toString().isEmpty) {
      throw Exception('Student login did not return an access token.');
    }

    await saveStudentToken(token.toString());

    return data;
  }

  // --------------------------------------------------
  // Admin login
  // --------------------------------------------------

  static Future<Map<String, dynamic>> adminLogin({
    required String email,
    required String password,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/admin/login'),
          headers: _headers,
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(requestTimeout);

    final data = _parseResponse(response);
    final token = data['access_token'];

    if (token == null || token.toString().isEmpty) {
      throw Exception('Admin login did not return an access token.');
    }

    await saveAdminToken(token.toString());

    return data;
  }

  // --------------------------------------------------
  // Admin dashboard statistics
  // --------------------------------------------------

  static Future<Map<String, dynamic>> getAdminDashboard() async {
    final response = await http
        .get(
          Uri.parse('$baseUrl/api/admin/dashboard'),
          headers: await _adminHeaders,
        )
        .timeout(requestTimeout);

    return _parseResponse(response);
  }

  // --------------------------------------------------
  // Get all grievances (admin)
  // --------------------------------------------------

  static Future<List<dynamic>> getAdminGrievances({
    String? status,
    String? category,
  }) async {
    final query = <String, String>{};

    if (status != null && status.isNotEmpty) {
      query['status'] = status;
    }

    if (category != null && category.isNotEmpty) {
      query['category'] = category;
    }

    final uri = Uri.parse('$baseUrl/api/admin/grievances')
        .replace(queryParameters: query.isEmpty ? null : query);

    final response = await http
        .get(uri, headers: await _adminHeaders)
        .timeout(requestTimeout);

    final data = _parseResponse(response);
    final grievances = data['grievances'];

    return grievances is List ? grievances : [];
  }

  // --------------------------------------------------
  // Update grievance status (admin)
  // --------------------------------------------------

  static Future<Map<String, dynamic>> updateGrievanceStatus({
    required String grievanceId,
    required String status,
  }) async {
    final response = await http
        .patch(
          Uri.parse(
            '$baseUrl/api/admin/grievances/'
            '${Uri.encodeComponent(grievanceId)}/status',
          ),
          headers: await _adminHeaders,
          body: jsonEncode({'status': status}),
        )
        .timeout(requestTimeout);

    return _parseResponse(response);
  }

  // --------------------------------------------------
  // Get grievances for a student
  // --------------------------------------------------

  static Future<List<dynamic>> getStudentGrievances() async {
    final response = await http
        .get(
          Uri.parse('$baseUrl/api/grievances/me'),
          headers: await _studentHeaders,
        )
        .timeout(requestTimeout);

    final data = _parseResponse(response);
    final grievances = data['grievances'];

    return grievances is List ? grievances : [];
  }

  // --------------------------------------------------
  // Submit grievance (Student Authentication Required)
  // --------------------------------------------------

  static Future<Map<String, dynamic>> createGrievance({
    required String title,
    required String category,
    required String description,
    required String priority,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/grievances'),
          headers: await _studentHeaders,
          body: jsonEncode({
            'title': title.trim(),
            'category': category,
            'description': description.trim(),
            'priority': priority,
          }),
        )
        .timeout(requestTimeout);

    return _parseResponse(response);
  }

  // --------------------------------------------------
  // Ask university policy question (RAG)
  // --------------------------------------------------

  static Future<Map<String, dynamic>> askPolicyQuestion({
  required String question,
}) async {
  final response = await http
      .post(
        Uri.parse('$baseUrl/api/policy/ask'),
        headers: await _studentHeaders,
        body: jsonEncode({'question': question.trim()}),
      )
      .timeout(requestTimeout);

  return _parseResponse(response);
}

  // --------------------------------------------------
  // Generate recommendation from grievance details
  // --------------------------------------------------

  static Future<Map<String, dynamic>> resolveGrievance({
    required String title,
    required String description,
    String category = '',
    String priority = '',
    String department = '',
    String academicLevel = '',
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/grievances/resolve'),
          headers: _headers,
          body: jsonEncode({
            'title': title.trim(),
            'description': description.trim(),
            'category': category,
            'priority': priority,
            'department': department,
            'academic_level': academicLevel,
          }),
        )
        .timeout(requestTimeout);

    return _parseResponse(response);
  }

  // --------------------------------------------------
  // Resolve existing grievance (admin only)
  // --------------------------------------------------

  static Future<Map<String, dynamic>> resolveExistingGrievance({
    required String grievanceId,
    String academicLevel = '',
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/grievances/resolve-existing'),
          headers: await _adminHeaders,
          body: jsonEncode({
            'grievance_id': grievanceId.trim(),
            'academic_level': academicLevel.trim().toUpperCase(),
          }),
        )
        .timeout(requestTimeout);

    return _parseResponse(response);
  }
}
