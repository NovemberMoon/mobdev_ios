import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/api_error.dart';
import '../models/chat_message.dart';

class ApiService {
  static const String baseUrl = 'https://faerytea.name:8008';
  static const int defaultPageSize = 20;

  final Dio _dio;

  ApiService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 10),
              sendTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 15),
            ),
          );

  String thumbnailUrl(String link) => '$baseUrl/thumb/${_normalizePath(link)}';

  String fullImageUrl(String link) => '$baseUrl/img/${_normalizePath(link)}';

  Future<String> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _dio.post<String>(
        '/login',
        data: <String, String>{'name': username, 'pwd': password},
        options: Options(
          contentType: Headers.jsonContentType,
          responseType: ResponseType.plain,
        ),
      );

      final token = _cleanPlainToken(response.data);
      if (token.isEmpty) {
        throw const ApiException(type: ApiErrorType.server);
      }

      return token;
    } on ApiException {
      rethrow;
    } on DioException catch (error) {
      throw _mapDioException(error, isLogin: true);
    } catch (_) {
      throw const ApiException(type: ApiErrorType.unknown);
    }
  }

  Future<void> logout({required String token}) async {
    try {
      await _dio.post<Object?>(
        '/logout',
        options: Options(
          headers: _authHeaders(token),
          responseType: ResponseType.plain,
        ),
      );
    } catch (_) {
      // Локальный выход должен завершаться даже при недоступной сети.
    }
  }

  Future<List<String>> getChannels({required String token}) async {
    try {
      final response = await _dio.get<Object?>(
        '/channels',
        options: Options(headers: _authHeaders(token)),
      );

      final decoded = _decodeJsonIfNeeded(response.data);
      if (decoded is! List) {
        throw const FormatException('Expected channels list');
      }

      return decoded
          .map((item) => item.toString().trim())
          .where((name) => name.isNotEmpty)
          .toList();
    } on DioException catch (error) {
      throw _mapDioException(error);
    } on FormatException {
      throw const ApiException(type: ApiErrorType.server);
    } catch (_) {
      throw const ApiException(type: ApiErrorType.unknown);
    }
  }

  Future<List<ChatMessage>> getMessages({
    required String channel,
    required String token,
    String? lastKnownId,
    int limit = defaultPageSize,
  }) async {
    try {
      final encodedPath = '/${Uri(pathSegments: ['channel', channel]).path}';
      final queryParameters = <String, Object>{
        'limit': limit,
        'reverse': true,
        if (lastKnownId != null && lastKnownId.isNotEmpty)
          'lastKnownId': lastKnownId,
      };

      final response = await _dio.get<Object?>(
        encodedPath,
        queryParameters: queryParameters,
        options: Options(headers: _authHeaders(token)),
      );

      final decoded = _decodeJsonIfNeeded(response.data);
      if (decoded is! List) {
        throw const FormatException('Expected messages list');
      }

      return [for (final item in decoded) ChatMessage.fromJson(item)];
    } on DioException catch (error) {
      throw _mapDioException(error);
    } on FormatException {
      throw const ApiException(type: ApiErrorType.server);
    } catch (_) {
      throw const ApiException(type: ApiErrorType.unknown);
    }
  }

  Future<String> sendMessage({
    required String token,
    required String from,
    required String to,
    required String text,
  }) async {
    try {
      final response = await _dio.post<String>(
        '/messages',
        data: <String, Object>{
          'from': from,
          'to': to,
          'data': <String, Object>{
            'Text': <String, String>{'text': text},
          },
        },
        options: Options(
          headers: _authHeaders(token),
          contentType: Headers.jsonContentType,
          responseType: ResponseType.plain,
        ),
      );

      final serverId = _extractMessageId(response.data);
      if (serverId.isEmpty) {
        throw const ApiException(
          type: ApiErrorType.timeoutOrUncertain,
          mayHaveBeenDelivered: true,
        );
      }

      return serverId;
    } on ApiException {
      rethrow;
    } on DioException catch (error) {
      throw _mapDioException(error, isSendMessage: true);
    } catch (_) {
      throw const ApiException(
        type: ApiErrorType.timeoutOrUncertain,
        mayHaveBeenDelivered: true,
      );
    }
  }

  Map<String, String> _authHeaders(String token) {
    return <String, String>{'X-Auth-Token': token};
  }

  String _normalizePath(String path) {
    return path.startsWith('/') ? path.substring(1) : path;
  }

  Object? _decodeJsonIfNeeded(Object? raw) {
    return raw is String ? jsonDecode(raw) : raw;
  }

  String _cleanPlainToken(String? raw) {
    if (raw == null) return '';
    return raw.trim().replaceAll('"', '').replaceAll("'", '');
  }

  String _extractMessageId(String? raw) {
    if (raw == null) return '';
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map && decoded['id'] != null) {
          return decoded['id'].toString().trim();
        }
      } on FormatException {
        return '';
      }
    }

    return trimmed.replaceAll('"', '').replaceAll("'", '');
  }

  ApiException _mapDioException(
    DioException error, {
    bool isLogin = false,
    bool isSendMessage = false,
  }) {
    final statusCode = error.response?.statusCode;

    if (statusCode != null) {
      if (statusCode == 401 ||
          (isLogin &&
              (statusCode == 400 || statusCode == 403 || statusCode == 404))) {
        return ApiException(
          type: isLogin
              ? ApiErrorType.invalidCredentials
              : ApiErrorType.unauthorized,
          statusCode: statusCode,
          mayHaveBeenDelivered: false,
        );
      }

      if (statusCode >= 500) {
        return ApiException(
          type: ApiErrorType.server,
          statusCode: statusCode,
          mayHaveBeenDelivered: isSendMessage,
        );
      }

      return ApiException(
        type: ApiErrorType.unknown,
        statusCode: statusCode,
        mayHaveBeenDelivered: false,
      );
    }

    return switch (error.type) {
      DioExceptionType.connectionTimeout => const ApiException(
        type: ApiErrorType.connection,
        mayHaveBeenDelivered: false,
      ),
      DioExceptionType.connectionError => ApiException(
        type: ApiErrorType.connection,
        // При обрыве связи во время отправки запрос мог успеть дойти до сервера.
        mayHaveBeenDelivered: isSendMessage,
      ),
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.unknown => ApiException(
        type: isSendMessage
            ? ApiErrorType.timeoutOrUncertain
            : ApiErrorType.connection,
        mayHaveBeenDelivered: isSendMessage,
      ),
      _ => ApiException(
        type: ApiErrorType.unknown,
        mayHaveBeenDelivered: isSendMessage,
      ),
    };
  }
}
