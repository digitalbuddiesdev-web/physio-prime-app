import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../features/auth/presentation/doctor_login_screen.dart';
import '../../features/auth/providers/doctor_auth_provider.dart';
import '../../features/onboarding/presentation/permissions_screen.dart';
import '../../features/portal/domain/doctor_models.dart';
import '../../features/portal/presentation/doctor_appointment_chat_screen.dart';
import '../../features/portal/presentation/doctor_appointment_detail_screen.dart';
import '../../features/portal/presentation/doctor_appointments_screen.dart';
import '../../features/portal/presentation/doctor_finance_screen.dart';
import '../../features/portal/presentation/doctor_locations_screen.dart';
import '../../features/portal/presentation/doctor_notifications_screen.dart';
import '../../features/portal/presentation/doctor_overview_screen.dart';
import '../../features/portal/presentation/doctor_patients_screen.dart';
import '../../features/portal/presentation/doctor_profile_screen.dart';
import '../../features/portal/presentation/doctor_schedule_screen.dart';
import '../../features/portal/presentation/doctor_video_call_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import 'router_state.dart';

export 'router_state.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey globalBottomNavBarKey = GlobalKey();

bool _isDoctorSignedIn = false;

class AuthRouterRefresh extends ConsumerStatefulWidget {
  final Widget child;
  const AuthRouterRefresh({super.key, required this.child});

  @override
  ConsumerState<AuthRouterRefresh> createState() => _AuthRouterRefreshState();
}

class _AuthRouterRefreshState extends ConsumerState<AuthRouterRefresh> {
  @override
  Widget build(BuildContext context) {
    _isDoctorSignedIn = ref.watch(
      doctorAuthProvider.select((s) => s.isAuthenticated),
    );
    ref.listen<bool>(
      doctorAuthProvider.select((s) => s.isAuthenticated),
      (previous, next) {
        _isDoctorSignedIn = next;
        if (isAppInitialized) {
          appRouter.refresh();
        }
      },
    );
    return widget.child;
  }
}

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  redirect: (context, state) {
    final loc = state.matchedLocation;
    final isSplash = loc == '/splash';
    final isPerms = loc == '/permissions';
    final isLogin = loc == '/login';

    if (!isAppInitialized) {
      if (!isSplash) return '/splash';
      return null;
    }

    if (isSplash) {
      return _isDoctorSignedIn ? '/' : '/login';
    }
    if (isPerms) return null;

    if (!_isDoctorSignedIn && !isLogin) {
      return '/login';
    }
    if (_isDoctorSignedIn && isLogin) {
      return '/';
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/splash',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/permissions',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const PermissionsScreen(),
    ),
    GoRoute(
      path: '/login',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const DoctorLoginScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return ScaffoldWithDoctorNavBar(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const DoctorOverviewScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/appointments',
              builder: (context, state) => const DoctorAppointmentsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/patients',
              builder: (context, state) => const DoctorPatientsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/finance',
              builder: (context, state) => const DoctorFinanceScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const DoctorProfileScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/appointment/:bookingId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final id = state.pathParameters['bookingId'] ?? '';
        final initial = state.extra is DoctorAppointmentModel
            ? state.extra as DoctorAppointmentModel
            : null;
        final openPrescription =
            state.uri.queryParameters['openPrescription'] == 'true';
        return DoctorAppointmentDetailScreen(
          bookingId: id,
          initial: initial,
          openPrescription: openPrescription,
        );
      },
    ),
    GoRoute(
      path: '/appointment/:bookingId/chat',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final id = state.pathParameters['bookingId'] ?? '';
        final initial = state.extra is DoctorAppointmentModel
            ? state.extra as DoctorAppointmentModel
            : null;
        return DoctorAppointmentChatScreen(
          bookingId: id,
          appointment: initial,
        );
      },
    ),
    GoRoute(
      path: '/schedule',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const DoctorScheduleScreen(),
    ),
    GoRoute(
      path: '/locations',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const DoctorLocationsScreen(),
    ),
    GoRoute(
      path: '/notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const DoctorNotificationsScreen(),
    ),
    GoRoute(
      path: '/video-call/:bookingId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final id = state.pathParameters['bookingId'] ?? '';
        final patientName =
            state.extra is String ? state.extra as String : null;
        return DoctorVideoCallScreen(bookingId: id, patientName: patientName);
      },
    ),
  ],
);

class ScaffoldWithDoctorNavBar extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const ScaffoldWithDoctorNavBar({required this.navigationShell, super.key});

  void _onItemTapped(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = navigationShell.currentIndex;

    return Scaffold(
      extendBody: true,
      backgroundColor: const Color(0xFFF8FAFB),
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: RepaintBoundary(
            child: Container(
              key: globalBottomNavBarKey,
              height: 66,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(33),
                border: Border.all(
                  color: const Color(0xFFF1F5F9),
                  width: 1.2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x140F172A),
                    blurRadius: 20,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _NavBarItem(
                    icon: LucideIcons.layoutDashboard,
                    label: 'Overview',
                    isSelected: selectedIndex == 0,
                    onTap: () => _onItemTapped(0),
                  ),
                  _NavBarItem(
                    icon: LucideIcons.calendarCheck,
                    label: 'Schedule',
                    isSelected: selectedIndex == 1,
                    onTap: () => _onItemTapped(1),
                  ),
                  _NavBarItem(
                    icon: LucideIcons.users,
                    label: 'Patients',
                    isSelected: selectedIndex == 2,
                    onTap: () => _onItemTapped(2),
                  ),
                  _NavBarItem(
                    icon: LucideIcons.wallet,
                    label: 'Earnings',
                    isSelected: selectedIndex == 3,
                    onTap: () => _onItemTapped(3),
                  ),
                  _NavBarItem(
                    icon: LucideIcons.userCheck,
                    label: 'Profile',
                    isSelected: selectedIndex == 4,
                    onTap: () => _onItemTapped(4),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF0891B2);
    const inactiveColor = Color(0xFF94A3B8);
    final color = isSelected ? activeColor : inactiveColor;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.2,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Container(
                width: 18,
                height: 2.5,
                decoration: BoxDecoration(
                  color: isSelected ? activeColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
