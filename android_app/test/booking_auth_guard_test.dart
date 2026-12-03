import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/core/router/app_router.dart';
import 'package:physio_prime_app/core/widgets/state_views.dart';
import 'package:physio_prime_app/features/appointments/domain/appointment_model.dart';
import 'package:physio_prime_app/features/appointments/providers/appointments_provider.dart';
import 'package:physio_prime_app/features/auth/data/auth_repository.dart';
import 'package:physio_prime_app/features/auth/domain/user_model.dart';
import 'package:physio_prime_app/features/auth/presentation/login_screen.dart';
import 'package:physio_prime_app/features/home/presentation/home_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({required this.authenticated, this.syncGate}) : super(ApiClient());

  bool authenticated;
  Completer<void>? syncGate;
  void Function(Session? session)? authStateCallback;

  static final UserModel user = UserModel.fromJson(<String, dynamic>{
    'id': 'guard-user',
    'email': 'guard@example.com',
    'name': 'Guard User',
  });

  @override
  bool get isAuthenticated => authenticated;

  @override
  void listenAuthStateChanges(void Function(Session? session) onSessionChange) {
    authStateCallback = onSessionChange;
  }

  void emitAuthState(Session? session) => authStateCallback?.call(session);

  @override
  Future<UserModel> syncUserProfile() async {
    if (syncGate != null) await syncGate!.future;
    return user;
  }
}

void main() {
  setUp(() {
    markAppInitialized();
  });

  Future<void> pumpRouter(
    WidgetTester tester, {
    required bool authenticated,
    Completer<void>? syncGate,
    _FakeAuthRepository? repository,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authRepositoryProvider.overrideWith(
            (ref) => repository ??
                _FakeAuthRepository(
                  authenticated: authenticated,
                  syncGate: syncGate,
                ),
          ),
          appointmentsProvider.overrideWith(
            (ref) => Future.value(<AppointmentModel>[]),
          ),
        ],
        child: AuthRouterRefresh(
          child: MaterialApp.router(routerConfig: appRouter),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('logged-out /bookings redirects to login', (tester) async {
    await pumpRouter(tester, authenticated: false);

    appRouter.go('/bookings');
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('logged-out /booking-checkout redirects to login instead of missing-data', (tester) async {
    await pumpRouter(tester, authenticated: false);

    appRouter.go('/booking-checkout');
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(MissingRouteDataScreen), findsNothing);
  });

  testWidgets('logged-in /booking-checkout stays on checkout', (tester) async {
    await pumpRouter(tester, authenticated: true);

    appRouter.go('/booking-checkout');
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(MissingRouteDataScreen), findsOneWidget);
  });

  testWidgets('logged-out / redirects to login', (tester) async {
    await pumpRouter(tester, authenticated: false);

    appRouter.go('/');
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('unresolved auth does not allow booking routes', (tester) async {
    await pumpRouter(
      tester,
      authenticated: true,
      syncGate: Completer<void>(),
    );

    appRouter.go('/bookings');
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('auth changes re-run the booking guard', (tester) async {
    final repo = _FakeAuthRepository(authenticated: true);
    await pumpRouter(tester, authenticated: true, repository: repo);

    appRouter.go('/');
    await tester.pumpAndSettle();
    appRouter.go('/bookings');
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsNothing);

    repo.authenticated = false;
    repo.emitAuthState(null);
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
