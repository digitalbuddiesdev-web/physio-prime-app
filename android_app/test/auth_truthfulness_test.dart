import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
// The Supabase constructor accepts a package:http client; http is already transitive.
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
import 'package:physio_prime_app/core/constants/api_constants.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/core/utils/api_error.dart';
import 'package:physio_prime_app/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _QueuedApiResponse {
  const _QueuedApiResponse(this.statusCode, this.data, {this.networkError = false});

  final int statusCode;
  final Object? data;
  final bool networkError;
}

class _QueueApiAdapter implements HttpClientAdapter {
  final List<_QueuedApiResponse> _queue = <_QueuedApiResponse>[];
  final List<String> calls = <String>[];

  void enqueue(int statusCode, Object? data) {
    _queue.add(_QueuedApiResponse(statusCode, data));
  }

  void enqueueNetworkError() {
    _queue.add(const _QueuedApiResponse(0, null, networkError: true));
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${options.method} ${options.path}');
    final queued = _queue.removeAt(0);
    if (queued.networkError) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'offline',
      );
    }
    return ResponseBody.fromString(
      jsonEncode(queued.data),
      queued.statusCode,
      headers: <String, List<String>>{
        'content-type': <String>['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeSupabaseHttpClient extends http.BaseClient {
  int tokenCalls = 0;
  int updateUserCalls = 0;

  void resetCounters() {
    tokenCalls = 0;
    updateUserCalls = 0;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    if (path.endsWith('/token')) {
      tokenCalls++;
      return _jsonResponse(200, _session('supabase-session-token'));
    }
    if (path.endsWith('/user')) {
      updateUserCalls++;
      return _jsonResponse(200, _session('supabase-session-token'));
    }
    if (path.endsWith('/signup')) {
      return _jsonResponse(200, _session('supabase-session-token'));
    }
    return _jsonResponse(404, <String, dynamic>{'message': 'unexpected $path'});
  }

  static Map<String, dynamic> _session(String accessToken) {
    return <String, dynamic>{
      'access_token': accessToken,
      'refresh_token': 'refresh-token',
      'token_type': 'bearer',
      'expires_in': 3600,
      'user': <String, dynamic>{
        'id': 'supabase-user-id',
        'email': 'meta@example.com',
        'phone': '9876543210',
        'aud': 'authenticated',
        'created_at': '2026-01-01T00:00:00Z',
        'user_metadata': <String, dynamic>{
          'name': 'Metadata Name',
          'gender': 'female',
          'dob': '1995-01-02',
        },
      },
    };
  }

  static http.StreamedResponse _jsonResponse(int statusCode, Object? body) {
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(jsonEncode(body))),
      statusCode,
      headers: <String, String>{'content-type': 'application/json'},
    );
  }
}

class _Harness {
  _Harness(this.adapter, this.supabaseHttp, this.repository);

  final _QueueApiAdapter adapter;
  final _FakeSupabaseHttpClient supabaseHttp;
  final AuthRepository repository;
}

Future<_Harness> _makeHarness([
  Map<String, String> initialStorage = const <String, String>{},
]) async {
  FlutterSecureStorage.setMockInitialValues(Map<String, String>.from(initialStorage));

  final adapter = _QueueApiAdapter();
  final apiClient = ApiClient();
  apiClient.dio.httpClientAdapter = adapter;

  final supabaseHttp = _FakeSupabaseHttpClient();
  final supabase = SupabaseClient(
    'https://example.supabase.co',
    'public-anon-key',
    httpClient: supabaseHttp,
    authOptions: const AuthClientOptions(
      autoRefreshToken: false,
      authFlowType: AuthFlowType.implicit,
    ),
  );
  await supabase.auth.signInWithPassword(
    email: 'meta@example.com',
    password: 'password',
  );
  addTearDown(supabase.dispose);
  supabaseHttp.resetCounters();

  return _Harness(adapter, supabaseHttp, AuthRepository(apiClient, supabase));
}

Map<String, dynamic> _backendUser([String id = 'backend-user-id']) {
  return <String, dynamic>{
    'user': <String, dynamic>{
      'id': id,
      'email': 'backend@example.com',
      'name': 'Backend Name',
    },
  };
}

Map<String, dynamic> _nestedLogin() {
  return <String, dynamic>{
    'session': <String, dynamic>{
      'access_token': 'nested-access',
      'refresh_token': 'nested-refresh',
      'expires_in': 3600,
    },
    'user': <String, dynamic>{
      'id': 'backend-user-id',
      'email': 'backend@example.com',
      'name': 'Backend Name',
    },
  };
}

Map<String, dynamic> _flatLogin() {
  return <String, dynamic>{
    'access_token': 'flat-access',
    'refresh_token': 'flat-refresh',
  };
}

void main() {
  group('AuthRepository.signInWithPassword truthfulness', () {
    test('stores nested session tokens before syncing the profile', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueue(200, _nestedLogin());
      harness.adapter.enqueue(200, _backendUser());

      final user = await harness.repository.signInWithPassword(
        email: 'patient@example.com',
        password: 'password',
      );

      final storage = const FlutterSecureStorage();
      expect(
        await storage.read(key: ApiConstants.tokenKey),
        equals('nested-access'),
      );
      expect(user.id, equals('backend-user-id'));
      expect(harness.adapter.calls, contains('POST /auth/login'));
      expect(
        harness.adapter.calls.indexOf('GET /auth/me'),
        greaterThan(harness.adapter.calls.indexOf('POST /auth/login')),
      );
    });

    test('accepts flat session tokens from the live login endpoint', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueue(200, _flatLogin());
      harness.adapter.enqueue(200, _backendUser());

      final user = await harness.repository.signInWithPassword(
        email: 'patient@example.com',
        password: 'password',
      );

      final storage = const FlutterSecureStorage();
      expect(
        await storage.read(key: ApiConstants.tokenKey),
        equals('flat-access'),
      );
      expect(user.id, equals('backend-user-id'));
      expect(harness.adapter.calls, contains('GET /auth/me'));
    });

    for (final statusCode in <int>[400, 401, 403, 429, 500]) {
      test('throws $statusCode without a Supabase password fallback', () async {
        final harness = await _makeHarness();
        harness.adapter.enqueue(
          statusCode,
          <String, dynamic>{'message': 'rejected'},
        );

        await expectLater(
          harness.repository.signInWithPassword(
            email: 'patient@example.com',
            password: 'password',
          ),
          throwsA(
            isA<ApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              statusCode,
            ),
          ),
        );
        expect(harness.supabaseHttp.tokenCalls, equals(0));
        expect(harness.adapter.calls, isNot(contains('GET /auth/me')));
      });
    }

    test('throws on a network error without a Supabase password fallback', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueueNetworkError();

      await expectLater(
        harness.repository.signInWithPassword(
          email: 'patient@example.com',
          password: 'password',
        ),
        throwsA(isA<ApiException>()),
      );
      expect(harness.supabaseHttp.tokenCalls, equals(0));
    });
  });

  group('AuthRepository.updateProfile truthfulness', () {
    for (final statusCode in <int>[401, 403, 429, 500]) {
      test('rethrows $statusCode without writing Supabase metadata', () async {
        final harness = await _makeHarness();
        harness.adapter.enqueue(
          statusCode,
          <String, dynamic>{'message': 'rejected'},
        );

        await expectLater(
          harness.repository.updateProfile(fullName: 'Changed Name'),
          throwsA(
            isA<ApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              statusCode,
            ),
          ),
        );
        expect(harness.supabaseHttp.updateUserCalls, equals(0));
      });
    }

    test('rethrows a network error without writing Supabase metadata', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueueNetworkError();

      await expectLater(
        harness.repository.updateProfile(fullName: 'Changed Name'),
        throwsA(isA<ApiException>()),
      );
      expect(harness.supabaseHttp.updateUserCalls, equals(0));
    });

    for (final statusCode in <int>[400, 422, 409]) {
      test('keeps validation error $statusCode rethrown', () async {
        final harness = await _makeHarness();
        harness.adapter.enqueue(
          statusCode,
          <String, dynamic>{'message': 'invalid'},
        );

        await expectLater(
          harness.repository.updateProfile(fullName: 'Changed Name'),
          throwsA(
            isA<ApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              statusCode,
            ),
          ),
        );
        expect(harness.supabaseHttp.updateUserCalls, equals(0));
      });
    }
  });

  group('AuthRepository.deleteAccount truthfulness', () {
    test('keeps the local session when the backend rejects deletion', () async {
      final harness = await _makeHarness(<String, String>{
        ApiConstants.tokenKey: 'saved-token',
        ApiConstants.userKey: 'saved-user',
      });
      harness.adapter.enqueue(500, <String, dynamic>{'message': 'down'});

      await expectLater(
        harness.repository.deleteAccount(),
        throwsA(isA<ApiException>()),
      );

      final storage = const FlutterSecureStorage();
      expect(await storage.read(key: ApiConstants.tokenKey), equals('saved-token'));
      expect(await storage.read(key: ApiConstants.userKey), equals('saved-user'));
    });

    test('clears the local session only after backend success', () async {
      final harness = await _makeHarness(<String, String>{
        ApiConstants.tokenKey: 'saved-token',
        ApiConstants.userKey: 'saved-user',
      });
      harness.adapter.enqueue(200, <String, dynamic>{'message': 'deleted'});

      await harness.repository.deleteAccount();

      expect(harness.adapter.calls, contains('DELETE /auth/me'));
      final storage = const FlutterSecureStorage();
      expect(await storage.read(key: ApiConstants.tokenKey), isNull);
      expect(await storage.read(key: ApiConstants.userKey), isNull);
    });
  });
}
