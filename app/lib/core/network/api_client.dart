import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../errors/app_exception.dart';

/// Supplies the current Firebase ID token (null when signed out).
typedef TokenProvider = Future<String?> Function();

/// The single gateway to the MediTrack REST API. It adds the Bearer token,
/// applies a timeout, unwraps the `{success, message, data}` envelope and turns
/// every failure into an [AppException] whose message is safe to show.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    required TokenProvider tokenProvider,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
  })  : _tokenProvider = tokenProvider,
        _http = httpClient ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final TokenProvider _tokenProvider;
  final http.Client _http;

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  /// Uploads raw bytes (a photo) with its MIME type.
  Future<dynamic> putBytes(String path, Uint8List bytes, String contentType) =>
      _send('PUT', path, bytes: bytes, contentType: contentType);

  /// Downloads a binary body (a photo) with the same auth and error handling.
  Future<Uint8List> getBytes(String path) async =>
      (await _send('GET', path, rawResponse: true)) as Uint8List;

  void close() => _http.close();

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    Uint8List? bytes,
    String? contentType,
    bool rawResponse = false,
  }) async {
    final String? token;
    try {
      token = await _tokenProvider();
    } on Object {
      throw const AuthException('Your session expired. Please sign in again.');
    }
    if (token == null) {
      throw const AuthException('Your session expired. Please sign in again.');
    }

    final request = http.Request(method, Uri.parse('$baseUrl$path').replace(queryParameters: query))
      ..headers['Authorization'] = 'Bearer $token'
      ..headers['Accept'] = 'application/json';
    if (bytes != null) {
      request.headers['Content-Type'] = contentType ?? 'application/octet-stream';
      request.bodyBytes = bytes;
    } else if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const AppException(
          'The server took too long to respond. Please try again.');
    } on http.ClientException {
      throw const AppException('Cannot reach the server. Check your connection.');
    }

    if (rawResponse && response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    }
    Map<String, dynamic>? envelope;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) envelope = decoded;
    } on FormatException {
      envelope = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (envelope == null) {
        throw const AppException('Unexpected response from the server.');
      }
      return envelope['data'];
    }
    throw _errorFor(response.statusCode, envelope);
  }

  AppException _errorFor(int status, Map<String, dynamic>? body) {
    final code = body?['code'];
    final message = body?['message'];
    if (status == 401) {
      return const AuthException('Your session expired. Please sign in again.');
    }
    if (status == 403 && code == 'PROFILE_NOT_SYNCED') {
      return const AppException(
          'Your profile is still being set up. Please sign in again.',
          statusCode: 403);
    }
    if (status == 400 && message is String) {
      return AppException(message, statusCode: 400);
    }
    if (status == 413) {
      return const AppException('That photo is too large. Choose a smaller one.',
          statusCode: 413);
    }
    if (status == 404) return const NotFoundException();
    if (status == 429) {
      return const AppException('Too many requests. Please wait a moment.',
          statusCode: 429);
    }
    return AppException('Server error. Please try again later.',
        statusCode: status);
  }
}
