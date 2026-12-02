import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
// The Supabase constructor accepts a package:http client; http is already transitive.
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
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
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    if (path.endsWith('/token') || path.endsWith('/signup')) {
      return _jsonResponse(200, <String, dynamic>{
        'access_token': 'access-token',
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
      });
    }
    return _jsonResponse(404, <String, dynamic>{'message': 'unexpected $path'});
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
  _Harness(this.adapter, this.supabase, this.repository);

  final _QueueApiAdapter adapter;
  final SupabaseClient supabase;
  final AuthRepository repository;
}

Future<_Harness> _makeHarness() async {
  FlutterSecureStorage.setMockInitialValues(<String, String>{});

  final adapter = _QueueApiAdapter();
  final apiClient = ApiClient();
  apiClient.dio.httpClientAdapter = adapter;

  final supabase = SupabaseClient(
    'https://example.supabase.co',
    'public-anon-key',
    httpClient: _FakeSupabaseHttpClient(),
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

  return _Harness(adapter, supabase, AuthRepository(apiClient, supabase));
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

void main() {
  group('AuthRepository.syncUserProfile fallback policy', () {
    test('falls back to Supabase metadata on HTTP 404', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueue(404, <String, dynamic>{'message': 'no row'});

      final user = await harness.repository.syncUserProfile();

      expect(user.id, equals('supabase-user-id'));
      expect(user.email, equals('meta@example.com'));
      expect(user.fullName, equals('Metadata Name'));
      expect(user.phone, equals('9876543210'));
      expect(user.gender, equals('female'));
      expect(user.dateOfBirth, equals('1995-01-02'));
    });

    test('falls back to Supabase metadata on 200 with user: null', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueue(200, <String, dynamic>{'user': null});

      final user = await harness.repository.syncUserProfile();

      expect(user.id, equals('supabase-user-id'));
      expect(user.fullName, equals('Metadata Name'));
    });

    test('rethrows 401 instead of falling back', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueue(401, <String, dynamic>{'message': 'expired'});

      await expectLater(
        harness.repository.syncUserProfile(),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            401,
          ),
        ),
      );
    });

    test('rethrows 403 instead of falling back', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueue(403, <String, dynamic>{'message': 'forbidden'});

      await expectLater(
        harness.repository.syncUserProfile(),
        throwsA(isA<ApiException>()),
      );
    });

    test('rethrows 429 instead of falling back', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueue(429, <String, dynamic>{'message': 'slow down'});

      await expectLater(
        harness.repository.syncUserProfile(),
        throwsA(isA<ApiException>()),
      );
    });

    test('rethrows 5xx instead of falling back', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueue(503, <String, dynamic>{'message': 'down'});

      await expectLater(
        harness.repository.syncUserProfile(),
        throwsA(isA<ApiException>()),
      );
    });

    test('rethrows network errors instead of falling back', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueueNetworkError();

      await expectLater(
        harness.repository.syncUserProfile(),
        throwsA(isA<ApiException>()),
      );
    });

    test('rethrows malformed bodies instead of falling back', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueue(200, <String, dynamic>{'user': 'not-a-map'});

      await expectLater(
        harness.repository.syncUserProfile(),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('AuthRepository.signUp phone patch policy', () {
    test('tolerates 404 from the initial phone patch', () async {
      final harness = await _makeHarness();
      harness.adapter.enqueue(404, <String, dynamic>{'message': 'no row'});
      harness.adapter.enqueue(200, _backendUser());

      await harness.repository.signUp(
        email: 'new@example.com',
        password: 'password',
        fullName: 'New Patient',
        phone: '9876543210',
      );

      expect(harness.adapter.calls, contains('PATCH /auth/me'));
      expect(harness.adapter.calls, contains('GET /auth/me'));
    });

    for (final statusCode in <int>[401, 403, 429, 500]) {
      test('rethrows $statusCode from the initial phone patch', () async {
        final harness = await _makeHarness();
        harness.adapter.enqueue(
          statusCode,
          <String, dynamic>{'message': 'rejected'},
        );
        harness.adapter.enqueue(200, _backendUser());

        await expectLater(
          harness.repository.signUp(
            email: 'new@example.com',
            password: 'password',
            fullName: 'New Patient',
            phone: '9876543210',
          ),
          throwsA(
            isA<ApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              statusCode,
            ),
          ),
        );
        expect(harness.adapter.calls, isNot(contains('GET /auth/me')));
      });
    }
  });
}
