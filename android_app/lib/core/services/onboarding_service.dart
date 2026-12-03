import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final onboardingServiceProvider = Provider<OnboardingService>((ref) {
  return OnboardingService();
});

/// Service managing first-time onboarding states, including
/// initial device permissions request and feature coach marks tour.
class OnboardingService {
  final FlutterSecureStorage _storage;

  static const String _permissionsKey = 'has_completed_permissions_v1';
  static const String _coachMarksKey = 'has_completed_coach_marks_v1';

  // In-memory cache for ultra-fast zero-latency checks
  bool? _cachedPermissionsCompleted;
  bool? _cachedCoachMarksCompleted;

  /// Synchronous read of the cached permissions state, or `null` if not yet loaded.
  bool? get cachedPermissionsCompleted => _cachedPermissionsCompleted;

  OnboardingService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  /// Check whether the user has already completed or skipped the initial permissions screen.
  Future<bool> hasCompletedPermissions() async {
    if (_cachedPermissionsCompleted != null) {
      return _cachedPermissionsCompleted!;
    }
    try {
      final value = await _storage.read(key: _permissionsKey);
      _cachedPermissionsCompleted = value == 'true';
    } catch (_) {
      _cachedPermissionsCompleted = false;
    }
    return _cachedPermissionsCompleted!;
  }

  /// Mark the permissions onboarding as completed (or skipped).
  Future<void> setPermissionsCompleted([bool completed = true]) async {
    _cachedPermissionsCompleted = completed;
    try {
      await _storage.write(
        key: _permissionsKey,
        value: completed ? 'true' : 'false',
      );
    } catch (_) {
      // In-memory fallback persists across current app session
    }
  }

  /// Check whether the user has completed or dismissed the coach marks walkthrough.
  Future<bool> hasCompletedCoachMarks() async {
    if (_cachedCoachMarksCompleted != null) {
      return _cachedCoachMarksCompleted!;
    }
    try {
      final value = await _storage.read(key: _coachMarksKey);
      _cachedCoachMarksCompleted = value == 'true';
    } catch (_) {
      _cachedCoachMarksCompleted = false;
    }
    return _cachedCoachMarksCompleted!;
  }

  /// Mark the coach marks walkthrough as completed (or skipped).
  Future<void> setCoachMarksCompleted([bool completed = true]) async {
    _cachedCoachMarksCompleted = completed;
    try {
      await _storage.write(
        key: _coachMarksKey,
        value: completed ? 'true' : 'false',
      );
    } catch (_) {
      // In-memory fallback persists across current app session
    }
  }

  /// Reset the coach marks flag to allow users to replay the app tour.
  Future<void> resetCoachMarks() async {
    _cachedCoachMarksCompleted = false;
    try {
      await _storage.delete(key: _coachMarksKey);
    } catch (_) {}
  }

  /// Reset all onboarding states (useful for testing and debug resets).
  Future<void> resetAll() async {
    _cachedPermissionsCompleted = false;
    _cachedCoachMarksCompleted = false;
    try {
      await _storage.delete(key: _permissionsKey);
      await _storage.delete(key: _coachMarksKey);
    } catch (_) {}
  }
}
