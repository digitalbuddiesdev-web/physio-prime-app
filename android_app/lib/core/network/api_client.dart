import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/api_constants.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final Set<String> _trustedAuthHosts = <String>{
  Uri.parse(ApiConstants.baseUrl).host,
  Uri.parse(ApiConstants.supabaseUrl).host,
};

bool isTrustedAuthHost(String host) {
  final normalized = host.trim().toLowerCase();
  if (normalized.isEmpty) return true;
  return _trustedAuthHosts.contains(normalized);
}

Uri? _resolveRedirectTarget(RequestOptions options, String? location) {
  if (location == null || location.trim().isEmpty) return null;
  final parsed = Uri.tryParse(location.trim());
  if (parsed == null) return null;
  return options.uri.resolveUri(parsed);
}

void _removeAuthorizationHeader(Map<String, dynamic> headers) {
  for (final key in headers.keys.toList()) {
    if (key.toLowerCase() == 'authorization') {
      headers.remove(key);
    }
  }
}

void stripAuthOnUntrustedRedirect(RequestOptions options, String? location) {
  final target = _resolveRedirectTarget(options, location);
  if (target == null) return;
  if (!isTrustedAuthHost(target.host)) {
    _removeAuthorizationHeader(options.headers);
  }
}

class ApiClient {
  late final Dio _dio;

  static bool get _isFlutterTest {
    if (kIsWeb) return false;
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  ApiClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        followRedirects: false,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // 1. Trusted-domain Bearer token injection + 401 refresh + transient GET retry
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (!isTrustedAuthHost(options.uri.host)) {
            _removeAuthorizationHeader(options.headers);
            return handler.next(options);
          }

          try {
            final session = Supabase.instance.client.auth.currentSession;
            final token = session?.accessToken;
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          } catch (_) {
            // Supabase client not initialized or no active session
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          final req = error.requestOptions;
          final location = error.response?.headers.value(HttpHeaders.locationHeader);
          final target = _resolveRedirectTarget(req, location);
          if (target != null) {
            if (!isTrustedAuthHost(target.host)) {
              stripAuthOnUntrustedRedirect(req, location);
              return handler.next(error);
            }

            final redirects = (req.extra['_trustedRedirects'] as int?) ?? 0;
            if (redirects < 5) {
              final next = req.copyWith(
                baseUrl: '',
                path: target.toString(),
                queryParameters: const <String, dynamic>{},
                extra: <String, dynamic>{
                  ...req.extra,
                  '_trustedRedirects': redirects + 1,
                },
              );
              try {
                final response = await _dio.fetch<dynamic>(next);
                return handler.resolve(response);
              } catch (_) {
                // Fall through to normal error handling
              }
            }
          }

          // Automatic 401 token refresh (once per request)
          if (!_isFlutterTest &&
              error.response?.statusCode == 401 &&
              req.extra['_retried401'] != true &&
              !req.path.contains('/auth/login') &&
              !req.path.contains('/auth/otp')) {
            try {
              final auth = Supabase.instance.client.auth;
              if (auth.currentSession?.refreshToken != null) {
                final refreshed = await auth.refreshSession();
                final newToken = refreshed.session?.accessToken;
                if (newToken != null && newToken.isNotEmpty) {
                  req.extra['_retried401'] = true;
                  req.headers['Authorization'] = 'Bearer $newToken';
                  final response = await _dio.fetch<dynamic>(req);
                  return handler.resolve(response);
                }
              }
            } catch (_) {
              // Fall through to normal error handling
            }
          }

          // Automatic retry for idempotent GET requests on transient failures
          final status = error.response?.statusCode;
          final isTransient = error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.receiveTimeout ||
              error.type == DioExceptionType.connectionError ||
              status == 502 ||
              status == 503 ||
              status == 504;

          final attempt = (req.extra['_retryAttempt'] as int?) ?? 0;
          if (!_isFlutterTest &&
              req.method.toUpperCase() == 'GET' &&
              isTransient &&
              attempt < 2) {
            req.extra['_retryAttempt'] = attempt + 1;
            await Future<void>.delayed(Duration(milliseconds: 350 * (attempt + 1)));
            try {
              final response = await _dio.fetch<dynamic>(req);
              return handler.resolve(response);
            } catch (_) {
              // Fall through if retry also fails
            }
          }

          return handler.next(error);
        },
      ),
    );

    // Compact error logging in debug builds (disabled in tests to keep output clean)
    if (kDebugMode && !_isFlutterTest) {
      _dio.interceptors.add(
        PrettyDioLogger(
          requestHeader: false,
          requestBody: false,
          responseBody: false,
          error: true,
          compact: true,
        ),
      );
    }
  }

  Dio get dio => _dio;

  // Convenience methods
  Future<Response<T>> get<T>(String path, {Map<String, dynamic>? queryParameters}) {
    return _dio.get<T>(path, queryParameters: queryParameters);
  }

  Future<Response<T>> post<T>(String path, {dynamic data}) {
    return _dio.post<T>(path, data: data);
  }

  Future<Response<T>> patch<T>(String path, {dynamic data}) {
    return _dio.patch<T>(path, data: data);
  }

  Future<Response<T>> delete<T>(String path, {dynamic data}) {
    return _dio.delete<T>(path, data: data);
  }
}
