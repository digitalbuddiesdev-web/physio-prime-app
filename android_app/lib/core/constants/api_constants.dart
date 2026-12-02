class ApiConstants {
  ApiConstants._();

  // Primary API Base URL & Live Website Origin
  static const String baseUrl = 'https://www.physio-prime.in/api/v1';
  static const String siteUrl = 'https://www.physio-prime.in';

  /// Resolves relative `/images/...` paths from the live website or returns absolute URLs unchanged.
  static String? resolveMediaUrl(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://') || trimmed.startsWith('assets/')) {
      return trimmed;
    }
    final normalized = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$siteUrl$normalized';
  }

  // Supabase Configuration
  static const String supabaseUrl = 'https://usrgvhubmbnyvxocjpga.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_HzkgcRrXEeCy6JplnnMvFQ_e987BBz2';
  static const String googleWebClientId =
      '609005376938-pa4gj324ella5e83tc5ljb7hbsd0gub8.apps.googleusercontent.com';

  // Razorpay Checkout Public Key (supply via --dart-define-from-file=env.json or --dart-define=RAZORPAY_KEY=...)
  static const String _razorpayKeyPrimary = String.fromEnvironment('RAZORPAY_KEY');
  static const String _razorpayKeyAlt = String.fromEnvironment('RAZORPAY_KEY_ID');
  static const String razorpayKey =
      _razorpayKeyPrimary != '' ? _razorpayKeyPrimary : _razorpayKeyAlt;
  static bool get isRazorpayTestMode => razorpayKey.startsWith('rzp_test_');

  // Support Contacts
  static const String supportPhone = '+919623204165';
  static const String supportEmail = 'care@physio-prime.in';
  static const String supportWhatsApp = 'https://wa.me/919623204165';

  // Storage Keys
  static const String tokenKey = 'physioprime_token';
  static const String userKey = 'physioprime_user';
  static const String cityKey = 'physio.city';
  static const String areaKey = 'physio.area';
}
