import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/api_error.dart';
import '../data/doctor_auth_repository.dart';

enum DoctorAuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}

class DoctorAuthState {
  final DoctorAuthStatus status;
  final DoctorAccountUser? user;
  final String? errorMessage;

  const DoctorAuthState({
    required this.status,
    this.user,
    this.errorMessage,
  });

  bool get isAuthenticated =>
      status == DoctorAuthStatus.authenticated && user != null;

  factory DoctorAuthState.initial() =>
      const DoctorAuthState(status: DoctorAuthStatus.initial);
  factory DoctorAuthState.loading() =>
      const DoctorAuthState(status: DoctorAuthStatus.loading);
  factory DoctorAuthState.authenticated(DoctorAccountUser user) =>
      DoctorAuthState(status: DoctorAuthStatus.authenticated, user: user);
  factory DoctorAuthState.unauthenticated() =>
      const DoctorAuthState(status: DoctorAuthStatus.unauthenticated);
  factory DoctorAuthState.error(String message) =>
      DoctorAuthState(status: DoctorAuthStatus.error, errorMessage: message);
}

final doctorAuthProvider =
    StateNotifierProvider<DoctorAuthNotifier, DoctorAuthState>((ref) {
  return DoctorAuthNotifier(ref.read(doctorAuthRepositoryProvider));
});

class DoctorAuthNotifier extends StateNotifier<DoctorAuthState> {
  final DoctorAuthRepository _repository;
  final Completer<void> _initialCompleter = Completer<void>();
  bool _manualSignInInFlight = false;

  Future<void> get initialSessionReady => _initialCompleter.future;

  DoctorAuthNotifier(this._repository) : super(DoctorAuthState.initial()) {
    _checkCurrentSession();
    _repository.listenAuthStateChanges((session) async {
      if (_manualSignInInFlight) return;
      if (session == null) {
        state = DoctorAuthState.unauthenticated();
      }
    });
  }

  Future<void> _checkCurrentSession() async {
    try {
      if (_repository.isAuthenticated) {
        final user = await _repository.verifyDoctorUser();
        state = DoctorAuthState.authenticated(user);
      } else {
        state = DoctorAuthState.unauthenticated();
      }
    } catch (_) {
      state = DoctorAuthState.unauthenticated();
    } finally {
      if (!_initialCompleter.isCompleted) {
        _initialCompleter.complete();
      }
    }
  }

  Future<bool> login(String identifier, String password) async {
    _manualSignInInFlight = true;
    state = DoctorAuthState.loading();
    try {
      final user = await _repository.signInWithPassword(
        identifier: identifier,
        password: password,
      );
      state = DoctorAuthState.authenticated(user);
      return true;
    } catch (e) {
      state = DoctorAuthState.error(ApiException.from(e).message);
      return false;
    } finally {
      _manualSignInInFlight = false;
    }
  }

  Future<bool> requestLoginOtp(String identifier) async {
    state = DoctorAuthState.loading();
    try {
      await _repository.requestLoginOtp(identifier);
      state = DoctorAuthState.unauthenticated();
      return true;
    } catch (e) {
      state = DoctorAuthState.error(ApiException.from(e).message);
      return false;
    }
  }

  Future<bool> verifyLoginOtp(String identifier, String otp) async {
    _manualSignInInFlight = true;
    state = DoctorAuthState.loading();
    try {
      final user = await _repository.verifyLoginOtp(
        identifier: identifier,
        otp: otp,
      );
      state = DoctorAuthState.authenticated(user);
      return true;
    } catch (e) {
      state = DoctorAuthState.error(ApiException.from(e).message);
      return false;
    } finally {
      _manualSignInInFlight = false;
    }
  }

  Future<bool> loginWithGoogle() async {
    _manualSignInInFlight = true;
    state = DoctorAuthState.loading();
    try {
      final user = await _repository.signInWithGoogle();
      if (user == null) {
        state = DoctorAuthState.unauthenticated();
        return false;
      }
      state = DoctorAuthState.authenticated(user);
      return true;
    } catch (e) {
      state = DoctorAuthState.error(ApiException.from(e).message);
      return false;
    } finally {
      _manualSignInInFlight = false;
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return null;
    } catch (e) {
      return ApiException.from(e).message;
    }
  }

  Future<void> logout() async {
    await _repository.signOut();
    state = DoctorAuthState.unauthenticated();
  }
}
