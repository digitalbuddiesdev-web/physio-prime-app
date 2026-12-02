import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants/api_constants.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  await Supabase.initialize(
    url: ApiConstants.supabaseUrl,
    publishableKey: ApiConstants.supabaseAnonKey,
  );
  await GoogleSignIn.instance.initialize(
    serverClientId: ApiConstants.googleWebClientId,
  );

  ErrorWidget.builder = buildErrorWidget;

  runApp(
    const ProviderScope(
      child: PhysioPrimeDoctorApp(),
    ),
  );
}

Widget buildErrorWidget(FlutterErrorDetails details) {
  if (kDebugMode) {
    debugPrint('CRITICAL_BUILD_ERROR: ${details.exception}\n${details.stack}');
  }
  return Material(
    color: const Color(0xFFF8FAFB),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                color: Color(0xFFE2E8F0),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.refresh_rounded,
                size: 30,
                color: Color(0xFF0891B2),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'PhysioPrime Doctor',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Something went wrong. Please try again.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}

class PhysioPrimeDoctorApp extends StatefulWidget {
  const PhysioPrimeDoctorApp({super.key});

  @override
  State<PhysioPrimeDoctorApp> createState() => _PhysioPrimeDoctorAppState();
}

class _PhysioPrimeDoctorAppState extends State<PhysioPrimeDoctorApp> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/images/pp_monogram.png'), context);
  }

  @override
  Widget build(BuildContext context) {
    return AuthRouterRefresh(
      child: MaterialApp.router(
        title: 'PhysioPrime Doctor',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: appRouter,
      ),
    );
  }
}
