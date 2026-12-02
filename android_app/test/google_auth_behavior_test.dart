import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/core/utils/api_error.dart';
import 'package:physio_prime_app/features/auth/data/auth_repository.dart';
import 'package:physio_prime_app/features/auth/domain/user_model.dart';
import 'package:physio_prime_app/features/auth/providers/auth_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeGoogleAuthRepository extends AuthRepository {
  _FakeGoogleAuthRepository({
    this.signInResult = false,
    this.signInError,
    this.syncError,
    bool isAuthenticated = false,
    this.syncGate,
    this.signInGate,
  }) : authenticated = isAuthenticated,
       super(ApiClient());

  bool signInResult;
  Object? signInError;
  Object? syncError;
  bool authenticated;
  Completer<void>? syncGate;
  Completer<void>? signInGate;

  int signInCalls = 0;
  int syncCalls = 0;
  void Function(Session? session)? authStateCallback;

  static final UserModel defaultUser = UserModel.fromJson(<String, dynamic>{
    'id': 'google-user',
    'email': 'google@example.com',
    'name': 'Google User',
  });

  @override
  bool get isAuthenticated => authenticated;

  @override
  void listenAuthStateChanges(void Function(Session? session) onSessionChange) {
    authStateCallback = onSessionChange;
  }

  void emitAuthState(Session? session) => authStateCallback?.call(session);

  @override
  Future<bool> signInWithGoogle() async {
    signInCalls++;
    if (signInError != null) throw signInError!;
    if (signInGate != null) await signInGate!.future;
    return signInResult;
  }

  @override
  Future<UserModel> syncUserProfile() async {
    syncCalls++;
    if (syncGate != null) await syncGate!.future;
    if (syncError != null) throw syncError!;
    return defaultUser;
  }
}

Session _session() {
  return Session(
    accessToken: 'token',
    tokenType: 'bearer',
    user: User(
      id: 'supabase-user',
      appMetadata: <String, dynamic>{},
      userMetadata: <String, dynamic>{},
      aud: 'authenticated',
      createdAt: '2026-01-01T00:00:00Z',
    ),
  );
}

void main() {
  test('cancelled Google sign-in returns false without syncing or an error', () async {
    final repo = _FakeGoogleAuthRepository();
    final container = ProviderContainer(
      overrides: <Override>[
        authRepositoryProvider.overrideWith((ref) => repo),
      ],
    );
    addTearDown(container.dispose);

    final success = await container.read(authStateProvider.notifier).loginWithGoogle();
    final state = container.read(authStateProvider);

    expect(success, isFalse);
    expect(repo.signInCalls, 1);
    expect(repo.syncCalls, 0);
    expect(state.status, AuthStatus.unauthenticated);
    expect(state.errorMessage, isNull);
  });

  test('Google sign-in failure returns false with an error and no sync', () async {
    final repo = _FakeGoogleAuthRepository(
      signInError: const ApiException('Google sign-in failed.'),
    );
    final container = ProviderContainer(
      overrides: <Override>[
        authRepositoryProvider.overrideWith((ref) => repo),
      ],
    );
    addTearDown(container.dispose);

    final success = await container.read(authStateProvider.notifier).loginWithGoogle();
    final state = container.read(authStateProvider);

    expect(success, isFalse);
    expect(repo.syncCalls, 0);
    expect(state.status, AuthStatus.error);
    expect(state.errorMessage, isNotNull);
  });

  test('successful Google sign-in syncs the profile once and authenticates', () async {
    final repo = _FakeGoogleAuthRepository(signInResult: true);
    final container = ProviderContainer(
      overrides: <Override>[
        authRepositoryProvider.overrideWith((ref) => repo),
      ],
    );
    addTearDown(container.dispose);

    final success = await container.read(authStateProvider.notifier).loginWithGoogle();
    final state = container.read(authStateProvider);

    expect(success, isTrue);
    expect(repo.syncCalls, 1);
    expect(state.status, AuthStatus.authenticated);
    expect(state.user?.id, _FakeGoogleAuthRepository.defaultUser.id);
  });

  test('profile sync failure after Google sign-in returns false with an error', () async {
    final repo = _FakeGoogleAuthRepository(
      signInResult: true,
      syncError: const ApiException('Profile sync failed.'),
    );
    final container = ProviderContainer(
      overrides: <Override>[
        authRepositoryProvider.overrideWith((ref) => repo),
      ],
    );
    addTearDown(container.dispose);

    final success = await container.read(authStateProvider.notifier).loginWithGoogle();
    final state = container.read(authStateProvider);

    expect(success, isFalse);
    expect(repo.syncCalls, 1);
    expect(state.status, AuthStatus.error);
    expect(state.errorMessage, isNotNull);
  });

  test('cold-start profile sync failure stays an error', () async {
    final repo = _FakeGoogleAuthRepository(
      isAuthenticated: true,
      syncError: const ApiException('Profile sync failed.'),
    );
    final container = ProviderContainer(
      overrides: <Override>[
        authRepositoryProvider.overrideWith((ref) => repo),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authStateProvider.notifier).checkCurrentSession();
    final state = container.read(authStateProvider);

    expect(state.status, AuthStatus.error);
    expect(state.errorMessage, contains('Profile sync failed.'));
  });

  test('auth-stream profile sync failure stays an error', () async {
    final repo = _FakeGoogleAuthRepository(
      syncError: const ApiException('Stream sync failed.'),
    );
    final container = ProviderContainer(
      overrides: <Override>[
        authRepositoryProvider.overrideWith((ref) => repo),
      ],
    );
    addTearDown(container.dispose);
    container.read(authStateProvider);

    repo.emitAuthState(_session());
    await Future<void>.delayed(Duration.zero);
    final state = container.read(authStateProvider);

    expect(state.status, AuthStatus.error);
    expect(state.errorMessage, contains('Stream sync failed.'));
  });

  test('auth-stream events during Google sign-in do not trigger extra syncs', () async {
    final signInGate = Completer<void>();
    final syncGate = Completer<void>();
    final repo = _FakeGoogleAuthRepository(
      signInResult: true,
      signInGate: signInGate,
      syncGate: syncGate,
    );
    final container = ProviderContainer(
      overrides: <Override>[
        authRepositoryProvider.overrideWith((ref) => repo),
      ],
    );
    addTearDown(container.dispose);

    final signIn = container.read(authStateProvider.notifier).loginWithGoogle();
    await Future<void>.delayed(Duration.zero);
    repo.emitAuthState(_session());
    repo.emitAuthState(_session());
    signInGate.complete();
    await Future<void>.delayed(Duration.zero);
    syncGate.complete();

    final success = await signIn;
    final state = container.read(authStateProvider);

    expect(success, isTrue);
    expect(repo.syncCalls, 1);
    expect(state.status, AuthStatus.authenticated);
  });
}
