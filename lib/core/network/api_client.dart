import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../location/current_location_service.dart';
import 'api_endpoints.dart';

dynamic _decodeJsonBody(String body) => jsonDecode(body);

/// Exception thrown when the backend returns `success: false` with an API message.
class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}

/// Persistent session storing the current auth token and user in memory and SharedPreferences.
class AuthSession {
  AuthSession._();

  static const _keyToken = 'auth_token';
  static const _keyUser = 'auth_user';

  static String? token;
  static Map<String, dynamic>? currentUser;

  static bool get isAuthenticated => token != null && token!.isNotEmpty;

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      token = prefs.getString(_keyToken);
      final rawUser = prefs.getString(_keyUser);
      if (rawUser != null && rawUser.isNotEmpty) {
        currentUser = jsonDecode(rawUser) as Map<String, dynamic>?;
      }
    } catch (_) {}
  }

  static Future<void> setSession({
    required String authToken,
    Map<String, dynamic>? user,
  }) async {
    token = authToken;
    final persistedCity = CurrentLocationService.selectedCity?.trim();
    if (persistedCity != null && persistedCity.isNotEmpty) {
      currentUser = <String, dynamic>{
        ...?user,
        'city': persistedCity,
      };
    } else {
      currentUser = user;
    }
    final userToSave = currentUser;
    try {
      SharedPreferences.getInstance()
          .then((prefs) {
            prefs.setString(_keyToken, authToken);
            if (userToSave != null) {
              prefs.setString(_keyUser, jsonEncode(userToSave));
            } else {
              prefs.remove(_keyUser);
            }
          })
          .catchError((_) {});
    } catch (_) {}
  }

  static Future<void> updateUser(Map<String, dynamic> user) async {
    currentUser = user;
    try {
      SharedPreferences.getInstance()
          .then((prefs) {
            prefs.setString(_keyUser, jsonEncode(user));
          })
          .catchError((_) {});
    } catch (_) {}
  }

  static Future<void> clear() async {
    token = null;
    currentUser = null;
    try {
      SharedPreferences.getInstance()
          .then((prefs) {
            prefs.remove(_keyToken);
            prefs.remove(_keyUser);
          })
          .catchError((_) {});
    } catch (_) {}
  }
}

/// Contract for the HTTP layer.
abstract class ApiClient {
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  });

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  });

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  });

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  });
}

/// Optional capability: clients that can send PATCH requests. Kept separate
/// from [ApiClient] so existing implementations don't all need a `patch`.
abstract class PatchApiClient {
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  });
}

/// Optional capability: clients that can send `multipart/form-data` PUT requests.
abstract class MultipartApiClient {
  Future<Map<String, dynamic>> putMultipart(
    String path, {
    Map<String, String>? fields,
    Map<String, String>? filePaths,
    Map<String, String>? headers,
  });
}

class HttpApiClient implements ApiClient, PatchApiClient, MultipartApiClient {
  final String baseUrl;
  final http.Client _client;
  String? authToken;

  static ApiClient shared = HttpApiClient();

  HttpApiClient({
    this.baseUrl = ApiEndpoints.baseUrl,
    http.Client? client,
    this.authToken,
  }) : _client = client ?? http.Client();

  Map<String, String> _buildHeaders(Map<String, String>? customHeaders) {
    final activeToken = authToken ?? AuthSession.token;
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (activeToken != null && activeToken.isNotEmpty)
        'Authorization': 'Bearer $activeToken',
      ...?customHeaders,
    };
  }

  static String _truncate(String text, [int maxLength = 600]) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}... (${text.length} chars)';
  }

  static Map<String, dynamic>? _redactBody(Map<String, dynamic>? body) {
    if (body == null) return null;
    if (!body.containsKey('password')) return body;
    return {...body, 'password': '***'};
  }

  Future<Map<String, dynamic>> _execute(
    String method,
    Uri uri,
    Future<http.Response> Function() send, {
    Map<String, dynamic>? body,
  }) async {
    final stopwatch = kDebugMode ? (Stopwatch()..start()) : null;
    if (kDebugMode) {
      debugPrint('[API] -> $method $uri');
      if (body != null) {
        debugPrint('[API]    Body: ${jsonEncode(_redactBody(body))}');
      }
    }

    try {
      final res = await send().timeout(const Duration(seconds: 20));
      if (kDebugMode) {
        stopwatch?.stop();
        debugPrint(
          '[API] <- $method $uri (${res.statusCode}, ${stopwatch?.elapsedMilliseconds ?? 0}ms)',
        );
        debugPrint('[API]    Response: ${_truncate(res.body)}');
      }
      final decoded = res.body.length > 50000
          ? await compute(_decodeJsonBody, res.body)
          : jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return {'data': decoded, 'statusCode': res.statusCode};
    } catch (e) {
      if (kDebugMode) {
        stopwatch?.stop();
        debugPrint(
          '[API] !! $method $uri ERROR (${stopwatch?.elapsedMilliseconds ?? 0}ms): $e',
        );
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    return _execute(
      'GET',
      uri,
      () => _client.get(uri, headers: _buildHeaders(headers)),
    );
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) {
    final uri = Uri.parse('$baseUrl$path');
    return _execute(
      'POST',
      uri,
      () => _client.post(
        uri,
        headers: _buildHeaders(headers),
        body: body == null ? null : jsonEncode(body),
      ),
      body: body,
    );
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) {
    final uri = Uri.parse('$baseUrl$path');
    return _execute(
      'PUT',
      uri,
      () => _client.put(
        uri,
        headers: _buildHeaders(headers),
        body: body == null ? null : jsonEncode(body),
      ),
      body: body,
    );
  }

  static MediaType _imageMediaTypeForPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    if (lower.endsWith('.gif')) return MediaType('image', 'gif');
    return MediaType('image', 'jpeg');
  }

  @override
  Future<Map<String, dynamic>> putMultipart(
    String path, {
    Map<String, String>? fields,
    Map<String, String>? filePaths,
    Map<String, String>? headers,
  }) {
    final uri = Uri.parse('$baseUrl$path');
    final activeToken = authToken ?? AuthSession.token;
    return _execute(
      'PUT',
      uri,
      () async {
        final request = http.MultipartRequest('PUT', uri);
        request.headers.addAll({
          'Accept': 'application/json',
          if (activeToken != null && activeToken.isNotEmpty)
            'Authorization': 'Bearer $activeToken',
          ...?headers,
        });
        if (fields != null && fields.isNotEmpty) {
          request.fields.addAll(fields);
        }
        if (filePaths != null) {
          for (final entry in filePaths.entries) {
            if (entry.value.isNotEmpty) {
              request.files.add(
                await http.MultipartFile.fromPath(
                  entry.key,
                  entry.value,
                  contentType: _imageMediaTypeForPath(entry.value),
                ),
              );
            }
          }
        }
        final streamed = await _client.send(request);
        return http.Response.fromStream(streamed);
      },
      body: fields?.map((k, v) => MapEntry(k, v as dynamic)),
    );
  }

  @override
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) {
    final uri = Uri.parse('$baseUrl$path');
    return _execute(
      'PATCH',
      uri,
      () => _client.patch(
        uri,
        headers: _buildHeaders(headers),
        body: body == null ? null : jsonEncode(body),
      ),
      body: body,
    );
  }

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) {
    final uri = Uri.parse('$baseUrl$path');
    return _execute(
      'DELETE',
      uri,
      () => _client.delete(
        uri,
        headers: _buildHeaders(headers),
        body: body == null ? null : jsonEncode(body),
      ),
      body: body,
    );
  }
}
