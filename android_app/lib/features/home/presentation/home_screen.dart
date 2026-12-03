import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/ist_time.dart';
import '../../appointments/providers/appointments_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../doctors/presentation/widgets/doctor_card.dart';
import '../../doctors/providers/doctors_provider.dart';
import '../data/home_repository.dart';
import '../domain/category_model.dart';
import '../providers/home_provider.dart';
import '../../../core/router/app_router.dart' show globalBottomNavBarKey;
import '../../../core/services/onboarding_service.dart';
import '../../../core/widgets/coach_mark_overlay.dart';
import '../../../core/widgets/skeleton_card.dart';
import '../../../core/widgets/staggered_entrance.dart';
import 'widgets/showcase_banners.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _locationKey = GlobalKey();
  final GlobalKey _searchKey = GlobalKey();
  final GlobalKey _categoriesKey = GlobalKey();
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
    if (ref.read(authStateProvider).status != AuthStatus.authenticated) return;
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
          targetKey: _locationKey,
          title: 'Service Location',
          description:
              'Select your city and neighborhood to discover nearby clinics and verify home visit coverage.',
          icon: LucideIcons.mapPin,
          borderRadius: BorderRadius.circular(12),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
        CoachMarkStep(
          targetKey: _searchKey,
          title: 'Find Specialists',
          description:
              'Search verified physiotherapists by medical specialty, doctor name, or specific symptoms.',
          icon: LucideIcons.search,
          borderRadius: BorderRadius.circular(26),
          padding: const EdgeInsets.all(4),
        ),
        CoachMarkStep(
          targetKey: _categoriesKey,
          title: 'Clinical Specialties',
          description:
              'Explore targeted care across Orthopedic, Sports Rehab, Neurological, and Pediatric departments.',
          icon: LucideIcons.layoutGrid,
          borderRadius: BorderRadius.circular(18),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        ),
        CoachMarkStep(
          targetKey: globalBottomNavBarKey,
          title: 'Quick Navigation',
          description:
              'Easily access your consultations, appointments, session history, and personal health profile.',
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showLocationPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer(
          builder: (sheetContext, sheetRef, _) {
            final locationsAsync = sheetRef.watch(locationsProvider);
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Select Your Service City',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.headingText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    locationsAsync.when(
                      data: (master) {
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: master.cities.map((city) {
                            final isSelected = sheetRef.watch(selectedCityProvider) == city.name;
                            return ChoiceChip(
                              label: Text(city.name),
                              selected: isSelected,
                              selectedColor: const Color(0xFF0891B2),
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : AppColors.headingText,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (val) {
                                if (val) {
                                  sheetRef.read(selectedCityProvider.notifier).state = city.name;
                                  sheetRef.read(selectedAreaProvider.notifier).state = null;
                                  Navigator.pop(ctx);
                                }
                              },
                            );
                          }).toList(),
                        );
                      },
                      loading: () => Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: const [
                          SkeletonCard(width: 72, height: 32, borderRadius: 16),
                          SkeletonCard(width: 56, height: 32, borderRadius: 16),
                          SkeletonCard(width: 64, height: 32, borderRadius: 16),
                        ],
                      ),
                      error: (error, stack) => _HomeSectionError(
                        message: 'Could not load locations',
                        onRetry: () => sheetRef.invalidate(locationsProvider),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  static String _iconAssetForCategory(String slug) {
    switch (slug) {
      case 'orthopedic':
        return 'assets/images/cat_orthopedic.png';
      case 'sports-injury':
        return 'assets/images/cat_sport_injury.png';
      case 'neurological':
        return 'assets/images/cat_neurological.png';
      case 'pediatrics':
        return 'assets/images/cat_pediatric.png';
      case 'cardio-pulmonary':
        return 'assets/images/cat_cardiac.png';
      case 'geriatric':
        return 'assets/images/cat_geriatric.png';
      case 'womens-health':
        return 'assets/images/cat_womens_health.png';
      default:
        return 'assets/images/cat_orthopedic.png';
    }
  }

  static String _shortCategoryName(CategoryModel cat) {
    switch (cat.slug) {
      case 'orthopedic':
        return 'Orthopedic';
      case 'sports-injury':
        return 'Sport injury';
      case 'neurological':
        return 'Neurological';
      case 'pediatrics':
        return 'Pediatric';
      case 'cardio-pulmonary':
        return 'Cardiac';
      case 'geriatric':
        return 'Geriatric';
      case 'womens-health':
        return "Women's Health";
      default:
        return cat.title.replaceAll(RegExp(r'\s+Doctor$', caseSensitive: false), '');
    }
  }

  Future<void> _refreshHome() async {
    ref.read(homeRepositoryProvider).clearCache();
    ref.invalidate(locationsProvider);
    ref.invalidate(categoriesProvider);
    ref.invalidate(symptomsProvider);
    ref.invalidate(allSymptomsProvider);
    ref.invalidate(homeDoctorsProvider);
    ref.invalidate(appointmentsProvider);
    await ref.read(notificationsProvider.notifier).load();
  }

  void _submitSearch(String rawQuery) {
    final query = rawQuery.trim();
    ref.read(doctorFilterProvider.notifier).update(
          (s) => s.copyWith(search: query.isEmpty ? '' : query),
        );
    context.push('/doctors');
  }

  Widget _categorySkeletons() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: 7,
      separatorBuilder: (_, _) => const SizedBox(width: 14),
      itemBuilder: (_, _) => const SkeletonCard(width: 72, height: 80, borderRadius: 16),
    );
  }

  Widget _symptomSkeletons() {
    return SizedBox(
      height: 94,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: 8,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, _) => const SkeletonCard(width: 66, height: 70, borderRadius: 16),
      ),
    );
  }

  Widget _doctorSkeletons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < 3; i++) ...[
            const SkeletonCard(width: double.infinity, height: 132, borderRadius: 20),
            if (i < 2) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedCity = ref.watch(selectedCityProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final symptomsAsync = ref.watch(symptomsProvider);
    final doctorsAsync = ref.watch(homeDoctorsProvider);
    final appointmentsAsync = ref.watch(appointmentsProvider);
    final authState = ref.watch(authStateProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final upcomingAppointment = appointmentsAsync.valueOrNull?.where((a) => a.isUpcoming).firstOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: const Color(0xFF0891B2),
          onRefresh: _refreshHome,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.only(bottom: 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              // ==========================================
              // 1. TOP HEADER (Logo, City, Notification)
              // ==========================================
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Brand Logo + Location Cluster
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/images/pp_monogram.png',
                          height: 32,
                          cacheHeight: 64,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichText(
                              text: const TextSpan(
                                text: 'Physio',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                  letterSpacing: -0.3,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Prime',
                                    style: TextStyle(
                                      color: Color(0xFF0891B2),
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 1),
                            InkWell(
                              key: _locationKey,
                              onTap: () => _showLocationPicker(context),
                              borderRadius: BorderRadius.circular(4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    LucideIcons.mapPin,
                                    size: 12,
                                    color: Color(0xFF94A3B8),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    selectedCity,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  const Icon(
                                    LucideIcons.chevronDown,
                                    size: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Notification Button
                    InkWell(
                      onTap: () {
                        if (authState.status == AuthStatus.authenticated) {
                          context.push('/notifications');
                        } else {
                          context.push('/login');
                        }
                      },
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
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.white, width: 1.5),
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
              ),

              // ==========================================
              // 2. SEARCH BAR
              // ==========================================
              Padding(
                key: _searchKey,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFF1F5F9)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x080F172A),
                              blurRadius: 10,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          onSubmitted: _submitSearch,
                          decoration: const InputDecoration(
                            hintText: 'Search Doctors, Symptoms...',
                            hintStyle: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                            ),
                            prefixIcon: Icon(
                              LucideIcons.search,
                              size: 19,
                              color: Color(0xFF94A3B8),
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: () => _submitSearch(_searchController.text),
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF14B8A6), Color(0xFF0891B2)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x2E0891B2),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          LucideIcons.slidersHorizontal,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ==========================================
              // 3. HERO SHOWCASE CAROUSEL
              // ==========================================
              const HeroShowcaseCarousel(),

              // ==========================================
              // 4. UPCOMING APPOINTMENTS / QUICK BOOKING
              // ==========================================
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        upcomingAppointment != null ? 'Upcoming Appointment' : 'Book a Session',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => context.go('/bookings'),
                      child: Text(
                        upcomingAppointment != null ? 'See All' : 'Explore All',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0891B2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (upcomingAppointment != null)
                InkWell(
                  onTap: () => context.push('/appointment-detail', extra: upcomingAppointment),
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF009AA6), Color(0xFF26B4BD)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33009AA6),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                          ),
                          child: ClipOval(
                            child: upcomingAppointment.doctor.photo != null && upcomingAppointment.doctor.photo!.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: upcomingAppointment.doctor.photo!,
                                    memCacheWidth: 156,
                                    memCacheHeight: 156,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Container(color: Colors.white24),
                                    errorWidget: (context, url, error) => const Icon(LucideIcons.user, color: Colors.white),
                                  )
                                : const Icon(LucideIcons.user, color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                upcomingAppointment.doctor.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  letterSpacing: -0.2,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                upcomingAppointment.doctor.title ?? 'Physiotherapy Session',
                                style: const TextStyle(
                                  color: Color(0xD9FFFFFF),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(LucideIcons.calendar, size: 14, color: Colors.white),
                                const SizedBox(width: 6),
                                Text(
                                  upcomingAppointment.calendarDate != null
                                      ? IstTime.shortDate(upcomingAppointment.calendarDate!)
                                      : (upcomingAppointment.date ?? 'Upcoming'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            if (upcomingAppointment.slot != null) ...[
                              const SizedBox(height: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(LucideIcons.clock, size: 14, color: Colors.white),
                                  const SizedBox(width: 6),
                                  Text(
                                    upcomingAppointment.slot!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              else
                InkWell(
                  onTap: () => context.push('/booking-flow'),
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF009AA6), Color(0xFF26B4BD)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33009AA6),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(LucideIcons.calendarCheck, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text(
                                'Book Certified Physiotherapist',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Home visits & online sessions from ₹799',
                                style: TextStyle(
                                  color: Color(0xD9FFFFFF),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Book Now',
                            style: TextStyle(
                              color: Color(0xFF009AA6),
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // ==========================================
              // 5. ALL CATEGORIES SECTION
              // ==========================================
              Column(
                key: _categoriesKey,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'All Categories',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => context.go('/bookings'),
                          child: const Text(
                            'See All',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0891B2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Categories Horizontal List (Live API + crisp icon assets)
                  RepaintBoundary(
                    child: SizedBox(
                      height: 98,
                      child: categoriesAsync.when(
                        data: (categories) {
                          if (categories.isEmpty) return const SizedBox.shrink();
                          return ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: categories.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 14),
                            itemBuilder: (context, index) {
                              final cat = categories[index];
                              return StaggeredEntrance(
                                index: index,
                                stepDelay: const Duration(milliseconds: 45),
                                beginOffset: const Offset(0, 0.08),
                                child: _CategoryTile(
                                  name: _shortCategoryName(cat),
                                  iconAsset: _iconAssetForCategory(cat.slug),
                                  onTap: () => context.push('/categories/${cat.slug}', extra: cat),
                                ),
                              );
                            },
                          );
                        },
                        loading: _categorySkeletons,
                        error: (_, _) => _HomeSectionError(
                          message: 'Could not load categories',
                          onRetry: () => ref.invalidate(categoriesProvider),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // ==========================================
              // 6. FIND SPECIALIST BY SYMPTOMS SECTION
              // ==========================================
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Find Specialist By Symptoms',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => context.push('/conditions'),
                      child: const Text(
                        'See All',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0891B2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Symptoms Horizontal List (Same UI as Categories Section)
              RepaintBoundary(
                child: symptomsAsync.when(
                  data: (symptoms) {
                    if (symptoms.isEmpty) return const SizedBox.shrink();

                    return SizedBox(
                      height: 94,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: symptoms.length,
                        separatorBuilder: (context, index) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final sym = symptoms[index];
                          return StaggeredEntrance(
                            index: index,
                            stepDelay: const Duration(milliseconds: 45),
                            beginOffset: const Offset(0, 0.08),
                            child: _SymptomTile(
                              name: sym.title,
                              imageUrl: sym.image,
                              onTap: () {
                                ref.read(doctorFilterProvider.notifier).update((s) => s.copyWith(symptom: sym.slug));
                                context.push('/doctors');
                              },
                            ),
                          );
                        },
                      ),
                    );
                  },
                  loading: _symptomSkeletons,
                  error: (error, stack) => _HomeSectionError(
                    message: 'Could not load symptoms',
                    onRetry: () => ref.invalidate(symptomsProvider),
                  ),
                ),
              ),

              // ==========================================
              // 6B. HOME CARETAKER & NURSING SHOWCASE
              // ==========================================
              const CaretakerShowcaseSection(),

              // ==========================================
              // 7. BEST DOCTORS SECTION
              // ==========================================
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Best Doctors',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => context.push('/doctors'),
                      child: const Text(
                        'See All',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0891B2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Real Doctor Data from Doctors Repository / API
              RepaintBoundary(
                child: doctorsAsync.when(
                  data: (doctors) {
                    if (doctors.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        child: Text(
                          'No doctors currently available.',
                          style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                        ),
                      );
                    }
                    // Render top real doctors using DoctorCard with staggered entrance
                    final displayDoctors = doctors.take(3).toList();
                    return Column(
                      children: [
                        for (var i = 0; i < displayDoctors.length; i++)
                          StaggeredEntrance(
                            index: i,
                            stepDelay: const Duration(milliseconds: 55),
                            beginOffset: const Offset(0, 0.05),
                            child: DoctorCard(doctor: displayDoctors[i]),
                          ),
                      ],
                    );
                  },
                  loading: _doctorSkeletons,
                  error: (error, stack) => _HomeSectionError(
                    message: 'Could not load doctors',
                    onRetry: () => ref.invalidate(homeDoctorsProvider),
                  ),
                ),
              ),

              const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeSectionError extends StatelessWidget {
  const _HomeSectionError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          const Icon(LucideIcons.alertCircle, size: 16, color: Color(0xFFEF4444)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final String name;
  final String iconAsset;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.name,
    required this.iconAsset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x080F172A),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: ClipOval(
                child: Center(
                  child: Image.asset(
                    iconAsset,
                    width: 36,
                    height: 36,
                    cacheWidth: 72,
                    cacheHeight: 72,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SymptomTile extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final VoidCallback onTap;

  const _SymptomTile({
    required this.name,
    this.imageUrl,
    required this.onTap,
  });

  Widget _buildImage() {
    if (imageUrl != null && imageUrl!.startsWith('http')) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: imageUrl!,
          width: 40,
          height: 40,
          memCacheWidth: 120,
          memCacheHeight: 120,
          fit: BoxFit.cover,
          placeholder: (context, url) => _fallbackIcon(),
          errorWidget: (context, error, stackTrace) => _fallbackIcon(),
        ),
      );
    }
    return _fallbackIcon();
  }

  Widget _fallbackIcon() {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: Color(0xFFEBF8FA),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        LucideIcons.activity,
        size: 20,
        color: Color(0xFF0891B2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x080F172A),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: ClipOval(
                child: Center(
                  child: _buildImage(),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
