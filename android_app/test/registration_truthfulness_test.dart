import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/features/auth/data/auth_repository.dart';
import 'package:physio_prime_app/features/auth/domain/user_model.dart';
import 'package:physio_prime_app/features/auth/providers/auth_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeRegistrationRepository extends AuthRepository {
  _FakeRegistrationRepository({required this.authenticated}) : super(ApiClient());

  bool authenticated;
  int signUpCalls = 0;
  int syncCalls = 0;

  static final UserModel user = UserModel.fromJson(<String, dynamic>{
    'id': 'registered-user',
    'email': 'user@example.com',
    'name': 'Registered User',
  });

  @override
  bool get isAuthenticated => authenticated;

  @override
  void listenAuthStateChanges(void Function(Session? session) onSessionChange) {}

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    signUpCalls++;
  }

  @override
  Future<UserModel> syncUserProfile() async {
    syncCalls++;
    return user;
  }
}

void main() {
  test('unconfirmed signup returns false without syncing', () async {
    final repo = _FakeRegistrationRepository(authenticated: false);
    final container = ProviderContainer(
      overrides: <Override>[authRepositoryProvider.overrideWith((ref) => repo)],
    );
    addTearDown(container.dispose);

    final success = await container.read(authStateProvider.notifier).register(
          email: 'user@example.com',
          password: 'password',
          fullName: 'Registered User',
        );
    final state = container.read(authStateProvider);

    expect(success, isFalse);
    expect(repo.signUpCalls, 1);
    expect(repo.syncCalls, 0);
    expect(state.status, AuthStatus.error);
    expect(state.errorMessage, contains('check your email'));
  });

  test('confirmed signup authenticates and syncs the profile', () async {
    final repo = _FakeRegistrationRepository(authenticated: true);
    final container = ProviderContainer(
      overrides: <Override>[authRepositoryProvider.overrideWith((ref) => repo)],
    );
    addTearDown(container.dispose);

    final success = await container.read(authStateProvider.notifier).register(
          email: 'user@example.com',
          password: 'password',
          fullName: 'Registered User',
        );
    final state = container.read(authStateProvider);

    expect(success, isTrue);
    expect(repo.signUpCalls, 1);
    expect(state.status, AuthStatus.authenticated);
    expect(state.user?.id, _FakeRegistrationRepository.user.id);
  });
}
