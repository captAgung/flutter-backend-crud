import 'dart:convert';
import 'base_url.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Default baseUrl is detected at runtime based on platform.
  // You can override it with `setBaseUrl()` if necessary.
  static String baseUrl = getBaseUrl();

  /// Override auto-detected base URL (useful for devices or remote servers)
  static void setBaseUrl(String url) => baseUrl = url;

  // Allow tests to inject a fake http.Client. Default is the real one.
  static http.Client client = http.Client();
  static void setClient(http.Client c) => client = c;
  static void resetClient() => client = http.Client();

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> saveRole(String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('role', role);
  }

  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('role');
  }

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  static Future<void> logout() async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/auth/logout');
    try {
      // Best effort: notify backend to blacklist token
      await client.post(url, headers: headers(token));
    } catch (e) {
      // ignore network errors on logout
    } finally {
      await clearToken();
    }
  }

  static Map<String, String> headers([String? token]) {
    final h = {'Content-Type': 'application/json'};
    if (token != null) h['Authorization'] = 'Bearer $token';
    return h;
  }

  static Future<Map<String, dynamic>> register(String name, String email, String password) async {
    final url = Uri.parse('$baseUrl/auth/register');
    final res = await client.post(url, body: jsonEncode({'name': name, 'email': email, 'password': password}), headers: headers());
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    final url = Uri.parse('$baseUrl/auth/login');
    final res = await client.post(url, body: jsonEncode({'email': email, 'password': password}), headers: headers());
    final result = _decodeToMap(res.body, res.statusCode);
    if (result.containsKey('user') && result['user'] is Map && (result['user']['role'] != null)) {
      await saveRole(result['user']['role']);
    }
    return result;
  }

  static Future<Map<String, dynamic>> sendOtp(String email) async {
    final url = Uri.parse('$baseUrl/auth/forgot');
    final res = await client.post(url, body: jsonEncode({'email': email}), headers: headers());
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> verifyOtp(String email, String otp) async {
    final url = Uri.parse('$baseUrl/auth/verify-otp');
    final res = await client.post(url, body: jsonEncode({'email': email, 'otp': otp}), headers: headers());
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> resetPassword(String email, String otp, String password) async {
    final url = Uri.parse('$baseUrl/auth/reset');
    final res = await client.post(url, body: jsonEncode({'email': email, 'otp': otp, 'password': password}), headers: headers());
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> getProfile() async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/users/profile');
    final res = await client.get(url, headers: headers(token));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> updateProfile(String name, String email, [String? password]) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/users/profile');
    final body = <String, dynamic>{'name': name, 'email': email};
    if (password != null && password.isNotEmpty) body['password'] = password;
    final res = await client.put(url, headers: headers(token), body: jsonEncode(body));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> deleteProfile() async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/users/profile');
    final res = await client.delete(url, headers: headers(token));
    return _decodeToMap(res.body, res.statusCode);
  }

  // ---- Admin APIs ----
  static Future<Map<String, dynamic>> getAdminProfile() async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/admin/profile');
    final res = await client.get(url, headers: headers(token));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> updateAdminProfile(String name, String email, [String? password]) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/admin/profile');
    final body = <String, dynamic>{'name': name, 'email': email};
    if (password != null && password.isNotEmpty) body['password'] = password;
    final res = await client.put(url, headers: headers(token), body: jsonEncode(body));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<List<dynamic>> adminListUsers() async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/admin/users');
    final res = await client.get(url, headers: headers(token));
    if (res.statusCode != 200) {
      // Try decode message and throw to be handled by caller
      try {
        final decoded = jsonDecode(res.body);
        final msg = decoded is Map && decoded['message'] != null ? decoded['message'] as String : 'Server error';
        throw Exception(msg);
      } catch (e) {
        throw Exception('Failed to fetch users (status ${res.statusCode})');
      }
    }
    return _decodeToList(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> adminGetUser(int id) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/admin/users/$id');
    final res = await client.get(url, headers: headers(token));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> adminCreateUser(String name, String email, String password, {String role = 'customer'}) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/admin/users');
    final res = await client.post(url, headers: headers(token), body: jsonEncode({'name': name, 'email': email, 'password': password, 'role': role}));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> adminUpdateUser(int id, String name, String email, {String? password, String role = 'customer'}) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/admin/users/$id');
    final body = <String, dynamic>{'name': name, 'email': email, 'role': role};
    if (password != null && password.isNotEmpty) body['password'] = password;
    final res = await client.put(url, headers: headers(token), body: jsonEncode(body));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> adminDeleteUser(int id) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/admin/users/$id');
    final res = await client.delete(url, headers: headers(token));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<List<dynamic>> fetchProducts() async {
    final url = Uri.parse('$baseUrl/products');
    final res = await client.get(url, headers: headers(await getToken()));
    return _decodeToList(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> fetchProduct(int id) async {
    final url = Uri.parse('$baseUrl/products/$id');
    final res = await client.get(url, headers: headers(await getToken()));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> createProduct(String name, String description, String price) async {
    final url = Uri.parse('$baseUrl/products');
    final token = await getToken();
    final res = await client.post(url, headers: headers(token), body: jsonEncode({'name': name, 'description': description, 'price': price}));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> updateProduct(int id, String name, String description, String price) async {
    final url = Uri.parse('$baseUrl/products/$id');
    final token = await getToken();
    final res = await client.put(url, headers: headers(token), body: jsonEncode({'name': name, 'description': description, 'price': price}));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> deleteProduct(int id) async {
    final url = Uri.parse('$baseUrl/products/$id');
    final token = await getToken();
    final res = await client.delete(url, headers: headers(token));
    return _decodeToMap(res.body, res.statusCode);
  }

  // Admin: fetch list of users
  static Future<List<dynamic>> fetchUsers() async {
    final url = Uri.parse('$baseUrl/users');
    final token = await getToken();
    final res = await client.get(url, headers: headers(token));
    if (res.statusCode != 200) {
      // try to decode error message and throw so UI can show it
      try {
        final decoded = jsonDecode(res.body);
        final msg = decoded is Map && decoded['message'] != null ? decoded['message'].toString() : 'Error fetching users';
        throw Exception(msg);
      } catch (e) {
        throw Exception('Error fetching users (status ${res.statusCode})');
      }
    }
    return _decodeToList(res.body, res.statusCode);
  }

  // Admin: delete user by id
  static Future<Map<String, dynamic>> deleteUser(int id) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/users/$id');
    final res = await client.delete(url, headers: headers(token));
    return _decodeToMap(res.body, res.statusCode);
  }

  // Admin: get user by id
  static Future<Map<String, dynamic>> fetchUser(int id) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/users/$id');
    final res = await client.get(url, headers: headers(token));
    return _decodeToMap(res.body, res.statusCode);
  }

  // Admin: update user
  static Future<Map<String, dynamic>> updateUser(int id, String name, String email, String role, [String? password]) async {
    final token = await getToken();
    final url = Uri.parse('$baseUrl/users/$id');
    final body = <String, dynamic>{'name': name, 'email': email, 'role': role};
    if (password != null && password.isNotEmpty) body['password'] = password;
    final res = await client.put(url, headers: headers(token), body: jsonEncode(body));
    return _decodeToMap(res.body, res.statusCode);
  }

  // Admin: create user (uses register endpoint with role)
  static Future<Map<String, dynamic>> createUser(String name, String email, String password, String role) async {
    final url = Uri.parse('$baseUrl/auth/register');
    final token = await getToken();
    final res = await client.post(url, headers: headers(token), body: jsonEncode({'name': name, 'email': email, 'password': password, 'role': role}));
    return _decodeToMap(res.body, res.statusCode);
  }

  static Map<String, dynamic> _decodeToMap(String body, int statusCode) {
    if (body.trim().isEmpty) return {'message': 'Empty response from server', 'statusCode': statusCode};
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'data': decoded, 'statusCode': statusCode};
    } catch (e) {
      return {'message': 'Invalid JSON from server', 'statusCode': statusCode};
    }
  }

  static List<dynamic> _decodeToList(String body, int statusCode) {
    if (body.trim().isEmpty) return <dynamic>[];
    try {
      final decoded = jsonDecode(body);
      if (decoded is List<dynamic>) return decoded;
      if (decoded is Map && decoded['data'] is List) return decoded['data'] as List<dynamic>;
      return <dynamic>[];
    } catch (e) {
      return <dynamic>[];
    }
  }
}
