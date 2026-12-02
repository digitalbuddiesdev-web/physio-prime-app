import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/api_error.dart';
import '../domain/user_model.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return AuthRepository(apiClient);
});

class AuthRepository {
  final ApiClient _apiClient;
  SupabaseClient? _supabaseInstance;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const List<String> _googleScopes = <String>['email', 'profile'];

  AuthRepository(this._apiClient, [this._supabaseInstance]);

  SupabaseClient get _supabase {
    if (_supabaseInstance != null) return _supabaseInstance!;
    _supabaseInstance = Supabase.instance.client;
    return _supabaseInstance!;
  }

  User? get currentSupabaseUser {
    try {
      return _supabase.auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  Session? get currentSession {
    try {
      return _supabase.auth.currentSession;
    } catch (_) {
      return null;
    }
  }

  bool get isAuthenticated => currentSession != null;

  static String? _normalize10DigitPhone(String? raw) {
    if (raw == null) return null;
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length == 10) return digits;
    return null;
  }

  static String? _normalizeIsoDob(String? raw) {
    if (raw == null) return null;
    final v = raw.trim();
    if (v.isEmpty) return null;
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v)) return v;
    final dmy = RegExp(r'^(\d{1,2})[/\-](\d{1,2})[/\-](\d{4})$').firstMatch(v);
    if (dmy != null) {
      final d = dmy.group(1)!.padLeft(2, '0');
      final m = dmy.group(2)!.padLeft(2, '0');
      final y = dmy.group(3)!;
      return '$y-$m-$d';
    }
    final parsed = DateTime.tryParse(v);
    if (parsed != null) {
      return '${parsed.year.toString().padLeft(4, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
    }
    return null;
  }

  static num? _extractPositiveNumber(String? raw) {
    if (raw == null) return null;
    final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(raw.trim());
    if (match == null) return null;
    final n = num.tryParse(match.group(1)!);
    return (n != null && n > 0) ? n : null;
  }

  /// Listen to Supabase Auth state changes (OAuth redirects, token refresh, sign-in/out)
  void listenAuthStateChanges(void Function(Session? session) onSessionChange) {
    try {
      _supabase.auth.onAuthStateChange.listen((data) async {
        if (data.session?.accessToken != null) {
          await _storage.write(key: ApiConstants.tokenKey, value: data.session!.accessToken);
        } else if (data.event == AuthChangeEvent.signedOut) {
          await _storage.delete(key: ApiConstants.tokenKey);
          await _storage.delete(key: ApiConstants.userKey);
        }
        onSessionChange(data.session);
      });
    } catch (_) {
      // Safe fallback when running in offline or test environments
    }
  }

  /// Sign In with Email or 10-Digit Mobile Number & Password using live `POST /auth/login`.
  Future<UserModel> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final identifier = email.trim();
    try {
      final res = await _apiClient.post('/auth/login', data: {
        'identifier': identifier,
        'password': password,
      });
      final data = res.data as Map<String, dynamic>? ?? const {};
      final session = data['session'] is Map
          ? Map<String, dynamic>.from(data['session'] as Map)
          : data;
      final refreshToken = session['refresh_token']?.toString();
      final accessToken = session['access_token']?.toString();

      if (refreshToken == null || refreshToken.isEmpty) {
        throw const ApiException(
          'We received an unexpected response from the server. Please try again.',
        );
      }
      final authRes = await _supabase.auth.setSession(refreshToken);
      final token = (accessToken != null && accessToken.isNotEmpty)
          ? accessToken
          : authRes.session?.accessToken;
      if (token != null && token.isNotEmpty) {
        await _storage.write(key: ApiConstants.tokenKey, value: token);
      }
      return await syncUserProfile();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Request a 6-digit WhatsApp Login OTP via live `POST /auth/otp/request`.
  Future<void> requestLoginOtp(String identifier) async {
    try {
      await _apiClient.post('/auth/otp/request', data: {
        'identifier': identifier.trim(),
      });
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Verify 6-digit WhatsApp Login OTP via live `POST /auth/otp/verify` and exchange magiclink hash.
  Future<UserModel> verifyLoginOtp({
    required String identifier,
    required String otp,
  }) async {
    try {
      final res = await _apiClient.post('/auth/otp/verify', data: {
        'identifier': identifier.trim(),
        'otp': otp.trim(),
      });
      final data = res.data as Map<String, dynamic>? ?? const {};
      final tokenHash = data['token_hash']?.toString();
      if (tokenHash == null || tokenHash.isEmpty) {
        throw const ApiException('Invalid or expired OTP code.');
      }
      final authRes = await _supabase.auth.verifyOTP(
        tokenHash: tokenHash,
        type: OtpType.magiclink,
      );
      if (authRes.session?.accessToken != null) {
        await _storage.write(key: ApiConstants.tokenKey, value: authRes.session!.accessToken);
      }
      return await syncUserProfile();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Sign Up with Email & Password
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    final normalizedPhone = _normalize10DigitPhone(phone);
    final response = await _supabase.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'name': fullName.trim(),
        'fullName': fullName.trim(),
        'phone': ?normalizedPhone,
      },
      emailRedirectTo: kIsWeb ? '${Uri.base.origin}/' : 'physioprime://auth-callback',
    );

    if (response.session?.accessToken != null) {
      await _storage.write(key: ApiConstants.tokenKey, value: response.session!.accessToken);
      if (normalizedPhone != null) {
        try {
          await _apiClient.patch('/auth/me', data: {
            'name': fullName.trim(),
            'phone': normalizedPhone,
          });
        } catch (e) {
          final apiErr = ApiException.from(e);
          if (!apiErr.isNotFound) throw apiErr;
        }
      }
      await syncUserProfile();
    }
  }

  /// Native Google Sign In: account sheet -> ID token -> Supabase session.
  Future<bool> signInWithGoogle() async {
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final authorization = await account.authorizationClient.authorizationForScopes(_googleScopes) ??
          await account.authorizationClient.authorizeScopes(_googleScopes);
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const ApiException('Google sign-in did not return an ID token.');
      }
      await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: authorization.accessToken,
      );
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      throw ApiException(e.description ?? 'Google sign-in failed. Please try again.');
    }
  }

  Future<void> _signOutGoogle() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Never block app logout when the Google plugin is unavailable.
    }
  }

  /// Send Password Reset Email
  Future<void> resetPassword(String email) async {
    final redirectUrl = kIsWeb
        ? '${Uri.base.origin}/forgot-password'
        : 'physioprime://reset-password';
    await _supabase.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: redirectUrl,
    );
  }

  /// Synchronize User Profile from Live Backend API (`GET /auth/me`)
  Future<UserModel> syncUserProfile() async {
    late final Object? body;
    try {
      body = (await _apiClient.get('/auth/me')).data;
    } catch (e) {
      final apiErr = ApiException.from(e);
      if (apiErr.isNotFound) return _userFromSupabaseMetadata();
      throw apiErr;
    }

    if (body is Map && body['user'] == null) {
      return _userFromSupabaseMetadata();
    }
    if (body is! Map || body['user'] is! Map) {
      throw const ApiException(
        'We received an unexpected response from the server. Please try again.',
      );
    }

    final user = UserModel.fromJson(Map<String, dynamic>.from(body['user'] as Map));
    await _storage.write(key: ApiConstants.userKey, value: user.id);
    return user;
  }

  UserModel _userFromSupabaseMetadata() {
    final supaUser = currentSupabaseUser;
    final meta = supaUser?.userMetadata ?? {};
    return UserModel.fromJson({
      'id': supaUser?.id ?? '',
      'email': supaUser?.email ?? '',
      'name': meta['name'] ?? meta['fullName'] ?? meta['full_name'],
      'phone': supaUser?.phone ?? meta['phone'],
      'gender': meta['gender'],
      'dob': meta['dob'] ?? meta['dateOfBirth'] ?? meta['date_of_birth'],
      'weight': meta['weight'],
      'height': meta['height'],
      'address': meta['address'],
    });
  }

  /// Update Profile Details matching exact live `PATCH /auth/me` Zod schema
  Future<UserModel> updateProfile({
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
    final payload = <String, dynamic>{};
    if (fullName != null && fullName.trim().isNotEmpty) {
      payload['name'] = fullName.trim();
    }
    if (phone != null) {
      final normPhone = _normalize10DigitPhone(phone);
      if (normPhone != null) {
        payload['phone'] = normPhone;
      } else if (phone.trim().isEmpty) {
        payload['phone'] = null;
      }
    }
    if (gender != null) {
      final g = gender.trim().toLowerCase();
      if (g == 'male' || g == 'female' || g == 'other') {
        payload['gender'] = g;
      }
    }
    if (dateOfBirth != null) {
      final isoDob = _normalizeIsoDob(dateOfBirth);
      if (isoDob != null) payload['dob'] = isoDob;
    }
    if (weight != null) {
      final w = _extractPositiveNumber(weight);
      if (w != null && w <= 500) payload['weight'] = w;
    }
    if (height != null) {
      final h = _extractPositiveNumber(height);
      if (h != null && h <= 250) payload['height'] = h;
    }
    if (address != null || city != null || area != null) {
      final addrObj = <String, dynamic>{};
      if (address != null && address.trim().isNotEmpty) addrObj['text'] = address.trim();
      if (city != null && city.trim().isNotEmpty) addrObj['city'] = city.trim();
      if (area != null && area.trim().isNotEmpty) addrObj['area'] = area.trim();
      payload['address'] = addrObj;
    }

    if (payload.isEmpty) {
      return await syncUserProfile();
    }

    try {
      final res = await _apiClient.patch('/auth/me', data: payload);
      final userData = res.data['user'] as Map<String, dynamic>;
      return UserModel.fromJson(userData);
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Change Account Password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final current = currentPassword.trim();
    if (current.isEmpty) {
      throw const ApiException('Please enter your current password.');
    }
    final supaUser = currentSupabaseUser;
    final email = supaUser?.email;
    final phone = email == null ? _normalize10DigitPhone(supaUser?.phone) : null;
    if (email == null && phone == null) {
      throw const ApiException(
        'This account has no password set. Please use password reset to continue.',
      );
    }
    await _supabase.auth.signInWithPassword(
      email: email,
      phone: phone,
      password: current,
    );
    await _supabase.auth.updateUser(
      UserAttributes(password: newPassword.trim()),
    );
  }

  /// Sign Out
  Future<void> signOut() async {
    await _supabase.auth.signOut();
    await _signOutGoogle();
    await _storage.delete(key: ApiConstants.tokenKey);
    await _storage.delete(key: ApiConstants.userKey);
  }

  /// Request Permanent Account Deletion
  Future<void> deleteAccount() async {
    try {
      await _apiClient.delete('/auth/me');
    } catch (e) {
      throw ApiException.from(e);
    }
    try {
      await _supabase.auth.signOut();
    } catch (_) {}
    await _signOutGoogle();
    await _storage.delete(key: ApiConstants.tokenKey);
    await _storage.delete(key: ApiConstants.userKey);
  }
}
