import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/router/app_router.dart' show globalBottomNavBarKey;
import '../../../core/services/onboarding_service.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/coach_mark_overlay.dart';
import '../../../core/widgets/skeleton_card.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../../auth/providers/doctor_auth_provider.dart';
import '../domain/doctor_models.dart';
import '../providers/doctor_portal_providers.dart';

class DoctorOverviewScreen extends ConsumerStatefulWidget {
  const DoctorOverviewScreen({super.key});

  @override
  ConsumerState<DoctorOverviewScreen> createState() =>
      _DoctorOverviewScreenState();
}

class _DoctorOverviewScreenState extends ConsumerState<DoctorOverviewScreen> {
  final GlobalKey _kpiKey = GlobalKey();
  final GlobalKey _todayScheduleKey = GlobalKey();
  final GlobalKey _quickActionsKey = GlobalKey();
  bool _hasScheduledTour = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_hasScheduledTour) {
        _hasScheduledTour = true;
        _checkAndStartTour();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final tourParam = GoRouterState.of(context).uri.queryParameters['tour'];
      if (tourParam == 'true') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _checkAndStartTour(force: true);
        });
      }
    } catch (_) {}
  }

  Future<void> _checkAndStartTour({bool force = false}) async {
    if (!mounted) return;
    final onboarding = ref.read(onboardingServiceProvider);
    if (!force) {
      final permsDone = await onboarding.hasCompletedPermissions();
      if (!permsDone) return;
      final completed = await onboarding.hasCompletedCoachMarks();
      if (completed) return;
    }

    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    _startCoachMarksTour();
  }

  void _startCoachMarksTour() {
    CoachMarksController.show(
      context: context,
      steps: [
        CoachMarkStep(
          targetKey: _kpiKey,
          title: 'Practice Performance KPIs',
          description:
              'Track today’s scheduled appointments, monthly earnings, available payout balance, and completed sessions at a glance.',
          icon: LucideIcons.trendingUp,
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.all(6),
        ),
        CoachMarkStep(
          targetKey: _quickActionsKey,
          title: 'Clinical Quick Actions',
          description:
              'Configure your weekly consultation windows, manage home-visit service locations, or request an instant payout.',
          icon: LucideIcons.slidersHorizontal,
          borderRadius: BorderRadius.circular(18),
          padding: const EdgeInsets.all(6),
        ),
        CoachMarkStep(
          targetKey: _todayScheduleKey,
          title: 'Today’s Clinical Queue',
          description:
              'Tap any appointment to start a session with WhatsApp OTP, collect UPI QR or cash, launch video calls, and issue prescriptions.',
          icon: LucideIcons.calendarCheck,
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.all(6),
        ),
        CoachMarkStep(
          targetKey: globalBottomNavBarKey,
          title: 'Doctor Portal Navigation',
          description:
              'Switch seamlessly between Overview, Appointments, Treated Patients & EHR, Earnings & Payouts, and your Clinical Profile.',
          icon: LucideIcons.compass,
          borderRadius: BorderRadius.circular(34),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        ),
      ],
      onComplete: () {
        ref.read(onboardingServiceProvider).setCoachMarksCompleted(true);
      },
      onSkip: () {
        ref.read(onboardingServiceProvider).setCoachMarksCompleted(true);
      },
    );
  }

  Future<void> _refreshAll() async {
    ref.invalidate(doctorProfileProvider);
    ref.invalidate(todayDoctorAppointmentsProvider);
    ref.invalidate(doctorEarningsSummaryProvider);
    ref.invalidate(doctorEarningsChartProvider);
    ref.invalidate(doctorPayoutSummaryProvider);
    ref.invalidate(doctorLocationsProvider);
    await ref.read(doctorNotificationsProvider.notifier).load();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(doctorAuthProvider);
    final profileAsync = ref.watch(doctorProfileProvider);
    final todayApptsAsync = ref.watch(todayDoctorAppointmentsProvider);
    final earningsAsync = ref.watch(doctorEarningsSummaryProvider);
    final chartAsync = ref.watch(doctorEarningsChartProvider);
    final payoutAsync = ref.watch(doctorPayoutSummaryProvider);
    final locationsAsync = ref.watch(doctorLocationsProvider);
    final unreadCount = ref.watch(doctorUnreadNotificationsCountProvider);

    final doctorName = profileAsync.valueOrNull?.name ??
        auth.user?.name ??
        'Doctor';
    final firstName = doctorName.replaceFirst(RegExp(r'^Dr\.?\s*', caseSensitive: false), '').split(' ').first;
    final profile = profileAsync.valueOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: const Color(0xFF0891B2),
          onRefresh: _refreshAll,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Top Brand & Notification Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/pp_monogram.png',
                          height: 32,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                RichText(
                                  text: const TextSpan(
                                    text: 'Physio',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                    children: [
                                      TextSpan(
                                        text: 'Prime',
                                        style: TextStyle(
                                          color: Color(0xFF0891B2),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE0F2FE),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'DOCTOR',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0369A1),
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              profile?.specialty ?? 'Clinical Practice Portal',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () => context.push('/notifications'),
                      borderRadius: BorderRadius.circular(22),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFFF1F5F9)),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0A000000),
                                  blurRadius: 10,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              LucideIcons.bell,
                              size: 20,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: 2,
                              top: 2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1.5,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 18,
                                  minHeight: 18,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.5,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    unreadCount > 9 ? '9+' : '$unreadCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // 2. Greeting & Profile Completion Alert (if incomplete)
                Text(
                  '${_greeting()}, Dr. $firstName',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Here is your clinical practice overview for today.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),

                if (profile != null && !profile.profileComplete) ...[
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () => context.go('/profile'),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            LucideIcons.alertTriangle,
                            color: Color(0xFFD97706),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Complete Your Doctor Profile',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                                if (profile.missingFields.isNotEmpty)
                                  Text(
                                    'Missing: ${profile.missingFields.join(', ')}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const Icon(
                            LucideIcons.chevronRight,
                            size: 18,
                            color: Color(0xFFD97706),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),

                // 3. 2x2 KPI Grid
                Container(
                  key: _kpiKey,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: StaggeredEntrance(
                              index: 0,
                              child: _KpiMetricCard(
                                icon: LucideIcons.calendarCheck,
                                iconBg: const Color(0xFFE0F2FE),
                                iconColor: const Color(0xFF0284C7),
                                label: "Today's Visits",
                                value: todayApptsAsync.when(
                                  data: (l) => '${l.length}',
                                  loading: () => '…',
                                  error: (_, _) => '0',
                                ),
                                subtitle: 'Scheduled today',
                                onTap: () => context.go('/appointments'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StaggeredEntrance(
                              index: 1,
                              child: _KpiMetricCard(
                                icon: LucideIcons.indianRupee,
                                iconBg: const Color(0xFFDCFCE7),
                                iconColor: const Color(0xFF15803D),
                                label: 'Monthly Earned',
                                value: earningsAsync.when(
                                  data: (s) =>
                                      Money.fromPaise(s.totalEarningsPaise),
                                  loading: () => '…',
                                  error: (_, _) => '₹0',
                                ),
                                subtitle: 'Net this month',
                                onTap: () => context.go('/finance'),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: StaggeredEntrance(
                              index: 2,
                              child: _KpiMetricCard(
                                icon: LucideIcons.wallet,
                                iconBg: const Color(0xFFFEF3C7),
                                iconColor: const Color(0xFFD97706),
                                label: 'Available Payout',
                                value: payoutAsync.when(
                                  data: (p) =>
                                      Money.fromPaise(p.availableBalancePaise),
                                  loading: () => '…',
                                  error: (_, _) => '₹0',
                                ),
                                subtitle: 'Ready to withdraw',
                                onTap: () => context.go('/finance'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StaggeredEntrance(
                              index: 3,
                              child: _KpiMetricCard(
                                icon: LucideIcons.checkCircle2,
                                iconBg: const Color(0xFFCCFBF1),
                                iconColor: const Color(0xFF0D9488),
                                label: 'Completed Visits',
                                value: earningsAsync.when(
                                  data: (s) => '${s.completedCount}',
                                  loading: () => '…',
                                  error: (_, _) => '0',
                                ),
                                subtitle: 'Completed sessions',
                                onTap: () => context.go('/patients'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 4. Quick Clinical Actions Bar
                Container(
                  key: _quickActionsKey,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFF1F5F9)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x080F172A),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Practice Management',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionTile(
                              icon: LucideIcons.clock,
                              label: 'Weekly\nSchedule',
                              color: const Color(0xFF0891B2),
                              onTap: () => context.push('/schedule'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionTile(
                              icon: LucideIcons.mapPin,
                              label: 'Service\nLocations',
                              color: const Color(0xFF0D9488),
                              onTap: () => context.push('/locations'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionTile(
                              icon: LucideIcons.banknote,
                              label: 'Request\nPayout',
                              color: const Color(0xFF0284C7),
                              onTap: () => context.go('/finance'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 5. 7-Day Earnings Spark Bar Card
                chartAsync.when(
                  data: (points) {
                    if (points.isEmpty) return const SizedBox.shrink();
                    final recent = points.length > 7
                        ? points.sublist(points.length - 7)
                        : points;
                    final maxVal = recent.fold<int>(
                      1,
                      (prev, e) =>
                          e.earningsPaise > prev ? e.earningsPaise : prev,
                    );
                    return Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFF1F5F9)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Earnings Trend',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              InkWell(
                                onTap: () => context.go('/finance'),
                                child: const Text(
                                  'Full Ledger',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0891B2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 92,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (final pt in recent)
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Container(
                                            height: 58 *
                                                (pt.earningsPaise / maxVal)
                                                    .clamp(0.12, 1.0),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  Color(0xFF14B8A6),
                                                  Color(0xFF0891B2),
                                                ],
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            pt.date.length >= 10
                                                ? pt.date.substring(8, 10)
                                                : pt.date,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: Color(0xFF64748B),
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),

                // 6. Today's Clinical Appointments Queue
                Container(
                  key: _todayScheduleKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Today's Appointments",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.2,
                            ),
                          ),
                          InkWell(
                            onTap: () => context.go('/appointments'),
                            child: const Text(
                              'View All',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0891B2),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      todayApptsAsync.when(
                        data: (appts) {
                          if (appts.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 28,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFF1F5F9),
                                ),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    LucideIcons.calendarCheck,
                                    size: 34,
                                    color: Color(0xFF94A3B8),
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'No Appointments Scheduled Today',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Check all upcoming bookings or adjust your weekly availability.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  OutlinedButton(
                                    onPressed: () =>
                                        context.go('/appointments'),
                                    child: const Text('Browse All Appointments'),
                                  ),
                                ],
                              ),
                            );
                          }
                          return Column(
                            children: [
                              for (var i = 0; i < appts.length; i++)
                                StaggeredEntrance(
                                  index: i,
                                  child: _OverviewAppointmentTile(
                                    appointment: appts[i],
                                    onTap: () => context.push(
                                      '/appointment/${Uri.encodeComponent(appts[i].bookingId)}',
                                      extra: appts[i],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                        loading: () => const Column(
                          children: [
                            SkeletonCard(height: 86, borderRadius: 18),
                            SizedBox(height: 10),
                            SkeletonCard(height: 86, borderRadius: 18),
                          ],
                        ),
                        error: (e, _) => Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.alertCircle,
                                color: Color(0xFFEF4444),
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Could not load today’s schedule',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                              TextButton(
                                onPressed: () => ref
                                    .invalidate(todayDoctorAppointmentsProvider),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 7. Active Service Locations Status
                locationsAsync.when(
                  data: (payload) {
                    final activeLocs =
                        payload.locations.where((l) => l.active).toList();
                    return Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFF1F5F9)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Active Service Locations',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              InkWell(
                                onTap: () => context.push('/locations'),
                                child: const Text(
                                  'Manage',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0891B2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (activeLocs.isEmpty)
                            const Text(
                              'No active service locations configured yet.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF64748B),
                              ),
                            )
                          else
                            for (final loc in activeLocs.take(3))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        LucideIcons.mapPin,
                                        size: 15,
                                        color: Color(0xFF15803D),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            loc.name,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                          Text(
                                            [loc.area, loc.city]
                                                .whereType<String>()
                                                .where((s) => s.isNotEmpty)
                                                .join(', '),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (loc.isPrimary)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE0F2FE),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: const Text(
                                          'Primary',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0284C7),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                        ],
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KpiMetricCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final String subtitle;
  final VoidCallback onTap;

  const _KpiMetricCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x080F172A),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 17, color: iconColor),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: iconColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewAppointmentTile extends StatelessWidget {
  final DoctorAppointmentModel appointment;
  final VoidCallback onTap;

  const _OverviewAppointmentTile({
    required this.appointment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isOnline = appointment.isOnline;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: isOnline
                      ? const Color(0xFFCCFBF1)
                      : const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isOnline ? LucideIcons.video : LucideIcons.home,
                  color: isOnline
                      ? const Color(0xFF0D9488)
                      : const Color(0xFF0284C7),
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.patientName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${appointment.timeSlot} · ${isOnline ? 'Online Video' : 'Home Visit'} · ${Money.fromPaise(appointment.feePaise)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: appointment.isCompleted
                      ? const Color(0xFFDCFCE7)
                      : (appointment.isSessionStarted
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFE0F2FE)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  appointment.isCompleted
                      ? 'Completed'
                      : (appointment.isSessionStarted
                          ? 'In Session'
                          : 'Upcoming'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: appointment.isCompleted
                        ? const Color(0xFF15803D)
                        : (appointment.isSessionStarted
                            ? const Color(0xFFD97706)
                            : const Color(0xFF0284C7)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
