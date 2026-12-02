import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/api_error.dart';

/// Authenticated user account from `GET /auth/me`.
class DoctorAccountUser {
  final int id;
  final String email;
  final String name;
  final String role;
  final String? phone;
  final String status;

  const DoctorAccountUser({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.phone,
    this.status = 'active',
  });

  bool get isDoctor => role.toLowerCase() == 'doctor';

  factory DoctorAccountUser.fromJson(Map<String, dynamic> json) {
    return DoctorAccountUser(
      id: json['id'] is int
          ? json['id'] as int
          : (int.tryParse(json['id']?.toString() ?? '0') ?? 0),
      email: json['email']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Doctor',
      role: json['role']?.toString() ?? '',
      phone: json['phone']?.toString(),
      status: json['status']?.toString() ?? 'active',
    );
  }
}

final doctorAuthRepositoryProvider = Provider<DoctorAuthRepository>((ref) {
  return DoctorAuthRepository(ref.read(apiClientProvider));
});

class DoctorAuthRepository {
  final ApiClient _apiClient;
  SupabaseClient? _supabaseInstance;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const List<String> _googleScopes = <String>['email', 'profile'];

  DoctorAuthRepository(this._apiClient, [this._supabaseInstance]);

  SupabaseClient get _supabase {
    if (_supabaseInstance != null) return _supabaseInstance!;
    _supabaseInstance = Supabase.instance.client;
    return _supabaseInstance!;
  }

  Session? get currentSession {
    try {
      return _supabase.auth.currentSession;
    } catch (_) {
      return null;
    }
  }

  bool get isAuthenticated => currentSession != null;

  void listenAuthStateChanges(void Function(Session? session) onSessionChange) {
    try {
      _supabase.auth.onAuthStateChange.listen((data) async {
        if (data.session?.accessToken != null) {
          await _storage.write(
            key: ApiConstants.tokenKey,
            value: data.session!.accessToken,
          );
        } else if (data.event == AuthChangeEvent.signedOut) {
          await _storage.delete(key: ApiConstants.tokenKey);
          await _storage.delete(key: ApiConstants.userKey);
        }
        onSessionChange(data.session);
      });
    } catch (_) {}
  }

  /// Signs in with email or 10-digit mobile number & password via live `POST /auth/login`
  /// and enforces `user.role == 'doctor'`.
  Future<DoctorAccountUser> signInWithPassword({
    required String identifier,
    required String password,
  }) async {
    try {
      final res = await _apiClient.post('/auth/login', data: {
        'identifier': identifier.trim(),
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
          'Unexpected response from server. Please try again.',
        );
      }
      final authRes = await _supabase.auth.setSession(refreshToken);
      final token = (accessToken != null && accessToken.isNotEmpty)
          ? accessToken
          : authRes.session?.accessToken;
      if (token != null && token.isNotEmpty) {
        await _storage.write(key: ApiConstants.tokenKey, value: token);
      }
      return await verifyDoctorUser();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Requests 6-digit WhatsApp OTP via `POST /auth/otp/request`.
  Future<void> requestLoginOtp(String identifier) async {
    try {
      await _apiClient.post('/auth/otp/request', data: {
        'identifier': identifier.trim(),
      });
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Verifies 6-digit WhatsApp OTP via `POST /auth/otp/verify` and checks doctor role.
  Future<DoctorAccountUser> verifyLoginOtp({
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
        await _storage.write(
          key: ApiConstants.tokenKey,
          value: authRes.session!.accessToken,
        );
      }
      return await verifyDoctorUser();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Native Google Sign-In followed by strict doctor role check.
  Future<DoctorAccountUser?> signInWithGoogle() async {
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final authorization = await account.authorizationClient
              .authorizationForScopes(_googleScopes) ??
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
      return await verifyDoctorUser();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw ApiException(
        e.description ?? 'Google sign-in failed. Please try again.',
      );
    }
  }

  /// Fetches `GET /auth/me` and verifies that the signed-in account has `role == 'doctor'`.
  /// If a patient or admin account logs in, signs out immediately and throws a clear message.
  Future<DoctorAccountUser> verifyDoctorUser() async {
    late final Object? body;
    try {
      body = (await _apiClient.get('/auth/me')).data;
    } catch (e) {
      throw ApiException.from(e);
    }

    if (body is! Map || body['user'] is! Map) {
      await signOut();
      throw const ApiException(
        'No doctor account found for these credentials.',
      );
    }

    final user = DoctorAccountUser.fromJson(
      Map<String, dynamic>.from(body['user'] as Map),
    );
    if (!user.isDoctor) {
      await signOut();
      throw ApiException(
        'This app is exclusively for PhysioPrime Doctors. Your account (${user.email}) is registered as "${user.role}". Please use the PhysioPrime Patient app instead.',
      );
    }

    await _storage.write(key: ApiConstants.userKey, value: '${user.id}');
    return user;
  }

  Future<void> resetPassword(String email) async {
    await _supabase.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: 'physioprimedoctor://reset-password',
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final current = currentPassword.trim();
    if (current.isEmpty) {
      throw const ApiException('Please enter your current password.');
    }
    final supaUser = _supabase.auth.currentUser;
    final email = supaUser?.email;
    if (email == null || email.isEmpty) {
      throw const ApiException(
        'Unable to verify current account email for password change.',
      );
    }
    await _supabase.auth.signInWithPassword(
      email: email,
      password: current,
    );
    await _supabase.auth.updateUser(
      UserAttributes(password: newPassword.trim()),
    );
  }

  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (_) {}
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _storage.delete(key: ApiConstants.tokenKey);
    await _storage.delete(key: ApiConstants.userKey);
  }
}
