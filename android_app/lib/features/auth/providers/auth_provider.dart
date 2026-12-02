import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/api_error.dart';
import '../data/auth_repository.dart';
import '../domain/user_model.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;

  const AuthState({
    required this.status,
    this.user,
    this.errorMessage,
  });

  factory AuthState.initial() => const AuthState(status: AuthStatus.initial);
  factory AuthState.loading() => const AuthState(status: AuthStatus.loading);
  factory AuthState.authenticated(UserModel user) => AuthState(status: AuthStatus.authenticated, user: user);
  factory AuthState.unauthenticated() => const AuthState(status: AuthStatus.unauthenticated);
  factory AuthState.error(String message) => AuthState(status: AuthStatus.error, errorMessage: message);
}

final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repo = ref.read(authRepositoryProvider);
  return AuthNotifier(repo);
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  bool _googleSignInInProgress = false;
  late final Future<void> _initialSessionReady;

  AuthNotifier(this._repository) : super(AuthState.initial()) {
    _initialSessionReady = checkCurrentSession();
    _repository.listenAuthStateChanges((session) async {
      if (_googleSignInInProgress) return;
      if (session != null) {
        try {
          final user = await _repository.syncUserProfile();
          state = AuthState.authenticated(user);
        } catch (e) {
          state = AuthState.error(ApiException.from(e).message);
        }
      } else {
        state = AuthState.unauthenticated();
      }
    });
  }

  Future<void> get initialSessionReady => _initialSessionReady;

  Future<void> checkCurrentSession() async {
    if (_repository.isAuthenticated) {
      try {
        final user = await _repository.syncUserProfile();
        state = AuthState.authenticated(user);
      } catch (e) {
        state = AuthState.error(ApiException.from(e).message);
      }
    } else {
      state = AuthState.unauthenticated();
    }
  }

  Future<bool> login(String identifier, String password) async {
    state = AuthState.loading();
    try {
      final user = await _repository.signInWithPassword(email: identifier, password: password);
      state = AuthState.authenticated(user);
      return true;
    } catch (e) {
      final msg = e is ApiException ? e.message : e.toString().replaceAll('Exception: ', '');
      state = AuthState.error(msg);
      return false;
    }
  }

  Future<bool> requestLoginOtp(String identifier) async {
    state = AuthState.loading();
    try {
      await _repository.requestLoginOtp(identifier);
      state = AuthState.unauthenticated();
      return true;
    } catch (e) {
      final msg = e is ApiException ? e.message : e.toString().replaceAll('Exception: ', '');
      state = AuthState.error(msg);
      return false;
    }
  }

  Future<bool> verifyLoginOtp(String identifier, String otp) async {
    state = AuthState.loading();
    try {
      final user = await _repository.verifyLoginOtp(identifier: identifier, otp: otp);
      state = AuthState.authenticated(user);
      return true;
    } catch (e) {
      final msg = e is ApiException ? e.message : e.toString().replaceAll('Exception: ', '');
      state = AuthState.error(msg);
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    state = AuthState.loading();
    try {
      await _repository.signUp(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
      );
      if (_repository.isAuthenticated) {
        final user = await _repository.syncUserProfile();
        state = AuthState.authenticated(user);
      } else {
        state = AuthState.error(
          'Account created. Please check your email to confirm your account before signing in.',
        );
        return false;
      }
      return true;
    } catch (e) {
      final msg = e is ApiException ? e.message : e.toString().replaceAll('Exception: ', '');
      state = AuthState.error(msg);
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    state = AuthState.loading();
    _googleSignInInProgress = true;
    try {
      final success = await _repository.signInWithGoogle();
      if (!success) {
        state = AuthState.unauthenticated();
        return false;
      }
      final user = await _repository.syncUserProfile();
      state = AuthState.authenticated(user);
      return true;
    } catch (e) {
      state = AuthState.error(ApiException.from(e).message);
      return false;
    } finally {
      _googleSignInInProgress = false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    try {
      await _repository.resetPassword(email);
      return true;
    } catch (e) {
      state = AuthState.error(ApiException.from(e).message);
      return false;
    }
  }

  Future<bool> updateProfile({
    String? fullName,
    String? phone,
    String? gender,
    String? dateOfBirth,
    String? weight,
    String? height,
    String? address,
    String? city,
    String? area,
  }) async {
    final prevUser = state.user;
    if (prevUser == null) return false;
    try {
      final updated = await _repository.updateProfile(
        fullName: fullName,
        phone: phone,
        gender: gender,
        dateOfBirth: dateOfBirth,
        weight: weight,
        height: height,
        address: address,
        city: city,
        area: area,
      );
      state = AuthState.authenticated(updated);
      return true;
    } catch (e) {
      // Preserve authenticated user on validation error instead of logging out UI
      state = AuthState(
        status: AuthStatus.authenticated,
        user: prevUser,
        errorMessage: ApiException.from(e).message,
      );
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return true;
    } catch (e) {
      state = AuthState.error(ApiException.from(e).message);
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.signOut();
    state = AuthState.unauthenticated();
  }

  Future<bool> deleteAccount() async {
    state = AuthState.loading();
    try {
      await _repository.deleteAccount();
      state = AuthState.unauthenticated();
      return true;
    } catch (e) {
      state = AuthState.error(ApiException.from(e).message);
      return false;
    }
  }
}
