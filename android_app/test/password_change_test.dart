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

class _NoopApiAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      '{}',
      200,
      headers: <String, List<String>>{'content-type': <String>['application/json']},
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeSupabaseHttpClient extends http.BaseClient {
  _FakeSupabaseHttpClient(this.user);

  final Map<String, dynamic> user;
  bool rejectPasswordGrant = false;
  int passwordGrantCalls = 0;
  int updateUserCalls = 0;
  Map<String, dynamic>? lastTokenBody;
  Map<String, dynamic>? lastUserBody;

  void resetCounters() {
    passwordGrantCalls = 0;
    updateUserCalls = 0;
    lastTokenBody = null;
    lastUserBody = null;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    final body = request is http.Request && request.body.isNotEmpty
        ? Map<String, dynamic>.from(jsonDecode(request.body) as Map)
        : <String, dynamic>{};

    if (path.endsWith('/token')) {
      if (request.url.queryParameters['grant_type'] == 'password') {
        passwordGrantCalls++;
        lastTokenBody = body;
        if (rejectPasswordGrant) {
          return _jsonResponse(400, <String, dynamic>{
            'error': 'invalid_grant',
            'error_description': 'Invalid login credentials',
          });
        }
      }
      return _jsonResponse(200, _session());
    }
    if (path.endsWith('/user')) {
      updateUserCalls++;
      lastUserBody = body;
      return _jsonResponse(200, _session());
    }
    if (path.endsWith('/signup')) return _jsonResponse(200, _session());
    return _jsonResponse(404, <String, dynamic>{'message': 'unexpected $path'});
  }

  Map<String, dynamic> _session() {
    return <String, dynamic>{
      'access_token': 'access-token',
      'refresh_token': 'refresh-token',
      'token_type': 'bearer',
      'expires_in': 3600,
      'user': user,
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
  _Harness(this.supabaseHttp, this.repository);

  final _FakeSupabaseHttpClient supabaseHttp;
  final AuthRepository repository;
}

Future<_Harness> _makeHarness(Map<String, dynamic> user) async {
  FlutterSecureStorage.setMockInitialValues(<String, String>{});

  final apiClient = ApiClient();
  apiClient.dio.httpClientAdapter = _NoopApiAdapter();

  final supabaseHttp = _FakeSupabaseHttpClient(user);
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

  return _Harness(supabaseHttp, AuthRepository(apiClient, supabase));
}

Map<String, dynamic> _user({String? email, String? phone}) {
  return <String, dynamic>{
    'id': 'supabase-user-id',
    'aud': 'authenticated',
    'created_at': '2026-01-01T00:00:00Z',
    'email': ?email,
    'phone': ?phone,
    'user_metadata': <String, dynamic>{'name': 'Metadata Name'},
  };
}

void main() {
  group('AuthRepository.changePassword', () {
    test('rejects a blank current password before any Supabase call', () async {
      final harness = await _makeHarness(_user(email: 'meta@example.com'));

      await expectLater(
        harness.repository.changePassword(
          currentPassword: '   ',
          newPassword: 'new-password',
        ),
        throwsA(isA<ApiException>()),
      );

      expect(harness.supabaseHttp.passwordGrantCalls, equals(0));
      expect(harness.supabaseHttp.updateUserCalls, equals(0));
    });

    test('verifies an email account before updating the password', () async {
      final harness = await _makeHarness(_user(email: 'meta@example.com'));

      await harness.repository.changePassword(
        currentPassword: 'old-password',
        newPassword: 'new-password',
      );

      expect(harness.supabaseHttp.passwordGrantCalls, equals(1));
      expect(
        harness.supabaseHttp.lastTokenBody,
        containsPair('email', 'meta@example.com'),
      );
      expect(
        harness.supabaseHttp.lastTokenBody,
        containsPair('password', 'old-password'),
      );
      expect(harness.supabaseHttp.updateUserCalls, equals(1));
      expect(
        harness.supabaseHttp.lastUserBody,
        containsPair('password', 'new-password'),
      );
    });

    test('verifies a phone-only account with a phone password grant', () async {
      final harness = await _makeHarness(_user(phone: '9876543210'));

      await harness.repository.changePassword(
        currentPassword: 'old-password',
        newPassword: 'new-password',
      );

      expect(harness.supabaseHttp.passwordGrantCalls, equals(1));
      expect(
        harness.supabaseHttp.lastTokenBody,
        containsPair('phone', '9876543210'),
      );
      expect(harness.supabaseHttp.updateUserCalls, equals(1));
    });

    test('rejects accounts with no email or phone', () async {
      final harness = await _makeHarness(_user());

      await expectLater(
        harness.repository.changePassword(
          currentPassword: 'old-password',
          newPassword: 'new-password',
        ),
        throwsA(
          isA<ApiException>().having(
            (error) => error.message.toLowerCase(),
            'message',
            contains('password reset'),
          ),
        ),
      );

      expect(harness.supabaseHttp.passwordGrantCalls, equals(0));
      expect(harness.supabaseHttp.updateUserCalls, equals(0));
    });

    test('does not update the password when verification fails', () async {
      final harness = await _makeHarness(_user(email: 'meta@example.com'));
      harness.supabaseHttp.rejectPasswordGrant = true;

      await expectLater(
        harness.repository.changePassword(
          currentPassword: 'wrong-password',
          newPassword: 'new-password',
        ),
        throwsA(isA<Exception>()),
      );

      expect(harness.supabaseHttp.passwordGrantCalls, equals(1));
      expect(harness.supabaseHttp.updateUserCalls, equals(0));
    });
  });
}
