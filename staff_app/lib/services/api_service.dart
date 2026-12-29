import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_push_service.dart';

class ApiService {
  static final ApiService instance = ApiService._();
  ApiService._();

  static const _tokenKey = 'wd_staff_token';
  static const _userKey = 'wd_staff_user';
  static const _baseUrlKey = 'wd_staff_base_url';
  static const _masterSettingsKey = 'wd_staff_master_settings';

  String? _token;
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _cachedMasterSettings;
  String _baseOrigin = 'https://ttbilling.in/woodcraft/api';

  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  Map<String, dynamic>? get cachedMasterSettings => _cachedMasterSettings;
  String get role => (_user?['role'] ?? '').toString();
  String get baseOrigin => _baseOrigin;
  String get apiBase => _baseOrigin.endsWith('/api') ? _baseOrigin : '$_baseOrigin/api';

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    final savedUrl = prefs.getString(_baseUrlKey);
    if (savedUrl != null && savedUrl.isNotEmpty) {
      _baseOrigin = savedUrl.replaceAll(RegExp(r'/+$'), '');
    }
    final userJson = prefs.getString(_userKey);
    if (userJson != null) {
      _user = jsonDecode(userJson) as Map<String, dynamic>;
    }
    final cachedSettingsJson = prefs.getString(_masterSettingsKey);
    if (cachedSettingsJson != null && cachedSettingsJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(cachedSettingsJson);
        if (decoded is Map) {
          _cachedMasterSettings = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }
    if (_token != null && _token!.isNotEmpty) {
      FirebasePushService.instance.syncTokenWithServer();
    }
  }

  Future<void> setBaseOrigin(String origin) async {
    _baseOrigin = origin.trim().replaceAll(RegExp(r'/+$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, _baseOrigin);
  }

  String mediaUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$_baseOrigin${path.startsWith('/') ? '' : '/'}$path';
  }

  Map<String, String> _headers({bool json = true}) {
    final h = <String, String>{};
    if (json) h['Content-Type'] = 'application/json';
    if (_token != null) {
      h['Authorization'] = 'Bearer $_token';
      h['X-Auth-Token'] = _token!;
    }
    return h;
  }

  dynamic _handleResponse(http.Response res) {
    dynamic data = {};
    if (res.body.isNotEmpty) {
      try {
        data = jsonDecode(res.body);
      } catch (_) {
        throw Exception('Unexpected server response (${res.statusCode})');
      }
    }
    if (res.statusCode >= 200 && res.statusCode < 300 && (data is! Map || data['success'] != false)) {
      return data;
    }
    final msg = data is Map ? data['message'] : null;
    throw Exception(msg ?? 'Request failed (${res.statusCode})');
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http
        .post(
          Uri.parse('$apiBase/auth/login'),
          headers: _headers(),
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _handleResponse(res) as Map<String, dynamic>;
    _token = data['token'] as String;
    _user = Map<String, dynamic>.from(data['user'] as Map);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, _token!);
    await prefs.setString(_userKey, jsonEncode(_user));
    unawaited(FirebasePushService.instance.syncTokenWithServer());
    return _user!;
  }

  Future<void> logout() async {
    await FirebasePushService.instance.unregisterTokenFromServer();
    _token = null;
    _user = null;
    _cachedMasterSettings = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    await prefs.remove(_masterSettingsKey);
  }

  Future<Map<String, dynamic>> get(String endpoint) async {
    final uri = Uri.parse('$apiBase$endpoint');
    final headers = _headers(json: false);
    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        final res = await http.get(uri, headers: headers).timeout(const Duration(seconds: 15));
        return Map<String, dynamic>.from(_handleResponse(res) as Map);
      } catch (e) {
        if (attempt == 0 && e.toString().contains('ClientException')) {
          await Future.delayed(const Duration(milliseconds: 450));
          continue;
        }
        rethrow;
      }
    }
    throw Exception('Network error. Please try again.');
  }

  Future<Uint8List> getBytes(String endpoint) async {
    final uri = Uri.parse('$apiBase$endpoint');
    final res = await http.get(uri, headers: _headers(json: false)).timeout(const Duration(seconds: 30));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return res.bodyBytes;
    }
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map && decoded['message'] != null) {
        throw Exception(decoded['message']);
      }
    } catch (_) {}
    throw Exception('Download failed (${res.statusCode})');
  }

  Future<Map<String, dynamic>> post(String endpoint, Map<String, dynamic> body) async {
    final res = await http.post(
      Uri.parse('$apiBase$endpoint'),
      headers: _headers(),
      body: jsonEncode(body),
    );
    return Map<String, dynamic>.from(_handleResponse(res) as Map);
  }

  Future<Map<String, dynamic>> put(String endpoint, Map<String, dynamic> body) async {
    final res = await http.put(
      Uri.parse('$apiBase$endpoint'),
      headers: _headers(),
      body: jsonEncode(body),
    );
    return Map<String, dynamic>.from(_handleResponse(res) as Map);
  }

  Future<Map<String, dynamic>> patch(String endpoint, Map<String, dynamic> body) async {
    final res = await http.patch(
      Uri.parse('$apiBase$endpoint'),
      headers: _headers(),
      body: jsonEncode(body),
    );
    return Map<String, dynamic>.from(_handleResponse(res) as Map);
  }

  Future<Map<String, dynamic>> delete(String endpoint) async {
    final res = await http.delete(Uri.parse('$apiBase$endpoint'), headers: _headers());
    return Map<String, dynamic>.from(_handleResponse(res) as Map);
  }

  Future<Map<String, dynamic>> uploadMultipart({
    required String endpoint,
    required String fileField,
    required List<int> fileBytes,
    required String filename,
    Map<String, String> fields = const {},
  }) async {
    final req = http.MultipartRequest('POST', Uri.parse('$apiBase$endpoint'));
    if (_token != null) {
      req.headers['Authorization'] = 'Bearer $_token';
      req.headers['X-Auth-Token'] = _token!;
    }
    req.fields.addAll(fields);
    req.files.add(http.MultipartFile.fromBytes(fileField, fileBytes, filename: filename));
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    return Map<String, dynamic>.from(_handleResponse(res) as Map);
  }

  Future<void> cacheMasterSettings(Map<String, dynamic> settings) async {
    _cachedMasterSettings = Map<String, dynamic>.from(settings);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_masterSettingsKey, jsonEncode(_cachedMasterSettings));
    } catch (_) {}
  }

  Future<void> _cacheMasterSettings(Map<String, dynamic> settings) => cacheMasterSettings(settings);

  /// Fetches Admin Master Settings (Order Form fields, labels, visibility, select masters, branches).
  /// Automatically falls back to `/orders/master-settings` when the live server's root `index.php`
  /// does not yet expose `/master-settings` directly.
  Future<Map<String, dynamic>> getMasterSettings() async {
    Map<String, dynamic>? response;
    try {
      final direct = await get('/master-settings');
      if (direct['settings'] is Map) {
        response = direct;
      }
    } catch (_) {}

    if (response == null) {
      try {
        final fallback = await get('/orders/master-settings');
        if (fallback['settings'] is Map) {
          response = fallback;
        }
      } catch (_) {}
    }

    if (response != null && response['settings'] is Map) {
      await _cacheMasterSettings(Map<String, dynamic>.from(response['settings'] as Map));
      return response;
    }

    if (_cachedMasterSettings != null) {
      return {'success': true, 'settings': Map<String, dynamic>.from(_cachedMasterSettings!)};
    }
    return <String, dynamic>{};
  }

  /// Fetches active Branches with automatic `/orders/branches` fallback.
  Future<Map<String, dynamic>> getBranches() async {
    try {
      final direct = await get('/branches');
      if (direct['branches'] is List) return direct;
    } catch (_) {}
    try {
      final fallback = await get('/orders/branches');
      if (fallback['branches'] is List) return fallback;
    } catch (_) {}
    final cachedBranches = _cachedMasterSettings?['branches'];
    if (cachedBranches is List) {
      return {'success': true, 'branches': List<dynamic>.from(cachedBranches)};
    }
    return <String, dynamic>{};
  }

  /// Updates Master Settings using POST with automatic `/orders/master-settings` fallback.
  Future<Map<String, dynamic>> updateMasterSettings(Map<String, dynamic> body) async {
    Map<String, dynamic> res;
    try {
      res = await post('/master-settings', body);
    } catch (_) {
      res = await post('/orders/master-settings', body);
    }
    if (res['settings'] is Map) {
      await _cacheMasterSettings(Map<String, dynamic>.from(res['settings'] as Map));
    }
    return res;
  }

  /// Adds a single new Select Box option entered via "Other" under its Master Settings label.
  Future<Map<String, dynamic>> addMasterSelectOption({
    required String fieldKey,
    required String value,
    String branchOrderPrefix = '',
  }) async {
    final payload = <String, dynamic>{
      'field_key': fieldKey,
      'value': value,
      if (branchOrderPrefix.trim().isNotEmpty) 'branch_order_prefix': branchOrderPrefix.trim(),
    };
    Map<String, dynamic> res;
    try {
      res = await post('/master-settings/add-option', payload);
    } catch (_) {
      res = await post('/orders/master-settings/add-option', payload);
    }
    if (res['settings'] is Map) {
      await _cacheMasterSettings(Map<String, dynamic>.from(res['settings'] as Map));
    }
    return res;
  }
}
