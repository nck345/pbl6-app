import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../../core/constants.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiService {
  final http.Client _client = http.Client();
  String? token;
  final Map<String, String> _geoCache = {};
  void Function()? onUnauthorized;

  Map<String, String> authHeaders({bool jsonBody = false}) {
    final h = <String, String>{};
    if (jsonBody) h['Content-Type'] = 'application/json';
    if (token != null && token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  Uri uri(String path) => Uri.parse('${AppConst.baseUrl}$path');

  Future<Map<String, dynamic>> _handle(http.Response res, String path) async {
    Map<String, dynamic> data = {};
    if (res.bodyBytes.isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}
    }
    if (res.statusCode == 401 && !path.startsWith('/api/auth/')) {
      onUnauthorized?.call();
      throw const ApiException(401, 'Phiên đăng nhập đã hết hạn.');
    }
    if (res.statusCode < 200 || res.statusCode >= 300 || data['ok'] == false) {
      final msg = (data['error'] ?? data['detail'] ?? 'HTTP ${res.statusCode}').toString();
      throw ApiException(res.statusCode, msg);
    }
    return data;
  }

  Future<Map<String, dynamic>> getJson(String path, {Duration timeout = const Duration(seconds: 15)}) async {
    final res = await _client.get(uri(path), headers: authHeaders()).timeout(timeout);
    return _handle(res, path);
  }

  Future<Map<String, dynamic>> postJson(String path, [Map<String, dynamic>? body, Duration timeout = const Duration(seconds: 25)]) async {
    final res = await _client
        .post(
          uri(path),
          headers: authHeaders(jsonBody: true),
          body: body == null ? null : jsonEncode(body),
        )
        .timeout(timeout);
    return _handle(res, path);
  }

  Future<Map<String, dynamic>> putJson(String path, Map<String, dynamic> body) async {
    final res = await _client
        .put(
          uri(path),
          headers: authHeaders(jsonBody: true),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 20));
    return _handle(res, path);
  }

  Future<Map<String, dynamic>> deleteJson(String path) async {
    final res = await _client
        .delete(uri(path), headers: authHeaders())
        .timeout(const Duration(seconds: 15));
    return _handle(res, path);
  }

  Future<Uint8List?> getBytes(String path) async {
    final res = await _client
        .get(uri(path), headers: authHeaders())
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) return res.bodyBytes;
    if (res.statusCode == 401) onUnauthorized?.call();
    return null;
  }

  Future<Map<String, dynamic>> uploadTrainingJob({
    required List<String> imagePaths,
    required String modelId,
    required int epochs,
    required int imgsz,
    required List<String> newClasses,
    required List<String> textPrompts,
  }) async {
    final req = http.MultipartRequest('POST', uri('/api/training/jobs'));
    req.headers.addAll(authHeaders());
    req.fields['model_id'] = modelId;
    req.fields['epochs'] = epochs.toString();
    req.fields['imgsz'] = imgsz.toString();
    req.fields['new_classes'] = jsonEncode(newClasses);
    req.fields['text_prompts'] = jsonEncode(textPrompts);
    for (final p in imagePaths) {
      req.files.add(await http.MultipartFile.fromPath('images', p));
    }
    final streamed = await req.send().timeout(const Duration(minutes: 2));
    final res = await http.Response.fromStream(streamed);
    return _handle(res, '/api/training/jobs');
  }

  Future<Map<String, dynamic>> uploadVoiceMessage(Uint8List wavBytes) async {
    final req = http.MultipartRequest('POST', uri('/api/caregiver/voice'));
    req.headers.addAll(authHeaders());
    req.files.add(http.MultipartFile.fromBytes('audio', wavBytes, filename: 'ptt.wav'));
    final streamed = await req.send().timeout(const Duration(seconds: 25));
    final res = await http.Response.fromStream(streamed);
    return _handle(res, '/api/caregiver/voice');
  }

  String? cachedAddress(double lat, double lng) =>
      _geoCache['${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}'];

  Future<String> reverseGeocodeVn(double lat, double lng) async {
    final key = '${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}';
    final cached = _geoCache[key];
    if (cached != null) return cached;
    try {
      final u = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lng&accept-language=vi',
      );
      final res = await _client
          .get(u, headers: {'Accept': 'application/json', 'User-Agent': 'BlindNavApp/1.0'})
          .timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return '';
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final addr = (data['address'] as Map?)?.cast<String, dynamic>() ?? {};
      final road = [addr['house_number'], addr['road']]
          .where((e) => e != null && e.toString().isNotEmpty)
          .join(' ');
      final parts = [
        road,
        addr['suburb'] ?? addr['quarter'] ?? addr['neighbourhood'] ?? addr['village'],
        addr['city_district'] ?? addr['district'] ?? addr['county'] ?? addr['town'],
        addr['city'] ?? addr['state'] ?? addr['province'],
      ]
          .where((e) => e != null && e.toString().trim().isNotEmpty)
          .map((e) => e.toString().trim())
          .toList();
      final name = parts.isNotEmpty
          ? parts.join(', ')
          : (data['display_name'] ?? '').toString().split(',').take(4).join(',').trim();
      if (name.isNotEmpty) _geoCache[key] = name;
      return name;
    } catch (_) {
      return '';
    }
  }

  void dispose() => _client.close();
}
