import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/fluid_pressable.dart';
import '../../../content/presentation/caretaker_modal.dart';
import '../../../doctors/providers/doctors_provider.dart';

class _ShowcaseSlideData {
  final String badge;
  final IconData badgeIcon;
  final Color badgeBg;
  final Color badgeTextColor;
  final String titlePrefix;
  final String titleAccent;
  final Color accentColor;
  final String subtitle;
  final String ctaLabel;
  final List<Color> cardGradient;
  final Color borderColor;
  final List<Color> ctaGradient;
  final Color glowColor;
  final String imageAsset;
  final void Function(BuildContext context, WidgetRef ref) onTap;

  const _ShowcaseSlideData({
    required this.badge,
    required this.badgeIcon,
    required this.badgeBg,
    required this.badgeTextColor,
    required this.titlePrefix,
    required this.titleAccent,
    required this.accentColor,
    required this.subtitle,
    required this.ctaLabel,
    required this.cardGradient,
    required this.borderColor,
    required this.ctaGradient,
    required this.glowColor,
    required this.imageAsset,
    required this.onTap,
  });
}

/// Interactive, auto-advancing showcase hero carousel on [HomeScreen].
/// Pauses automatically when animations are disabled or under widget tests.
class HeroShowcaseCarousel extends ConsumerStatefulWidget {
  const HeroShowcaseCarousel({super.key});

  @override
  ConsumerState<HeroShowcaseCarousel> createState() =>
      _HeroShowcaseCarouselState();
}

class _HeroShowcaseCarouselState extends ConsumerState<HeroShowcaseCarousel> {
  late final PageController _pageController;
  Timer? _autoSlideTimer;
  int _currentIndex = 0;

  static final List<_ShowcaseSlideData> _slides = [
    _ShowcaseSlideData(
      badge: 'HOME & CLINIC CARE',
      badgeIcon: LucideIcons.sparkles,
      badgeBg: const Color(0xFFD6F1F6),
      badgeTextColor: const Color(0xFF0E7490),
      titlePrefix: 'Book Prime\nPhysiotherapist for\n',
      titleAccent: 'Back & Neck Pain.',
      accentColor: const Color(0xFF0891B2),
      subtitle: 'Connect with certified experts for personalized recovery.',
      ctaLabel: 'Book Appointment',
      cardGradient: const [Color(0xFFEBF8FA), Color(0xFFDEF4F7)],
      borderColor: const Color(0xFFCBEBF0),
      ctaGradient: const [Color(0xFF0D9488), Color(0xFF0891B2)],
      glowColor: const Color(0x2E0891B2),
      imageAsset: 'assets/images/hero_doctor.png',
      onTap: (context, _) => context.go('/doctors'),
    ),
    _ShowcaseSlideData(
      badge: '24/7 VERIFIED ATTENDANTS',
      badgeIcon: LucideIcons.shieldCheck,
      badgeBg: const Color(0xFFD1FAE5),
      badgeTextColor: const Color(0xFF047857),
      titlePrefix: 'Trusted Home\nCaretaker &\n',
      titleAccent: 'Nursing Support.',
      accentColor: const Color(0xFF059669),
      subtitle: 'Police-cleared attendants for elderly & post-op home care.',
      ctaLabel: 'Request Caretaker',
      cardGradient: const [Color(0xFFECFDF5), Color(0xFFD7F8E8)],
      borderColor: const Color(0xFFA7F3D0),
      ctaGradient: const [Color(0xFF059669), Color(0xFF0D9488)],
      glowColor: const Color(0x2E059669),
      imageAsset: 'assets/images/banner_caretaker_3d.png',
      onTap: (context, _) => context.push('/caretaker?service=Caretaker'),
    ),
    _ShowcaseSlideData(
      badge: 'INSTANT TELE-REHAB',
      badgeIcon: LucideIcons.video,
      badgeBg: const Color(0xFFDBEAFE),
      badgeTextColor: const Color(0xFF0369A1),
      titlePrefix: 'HD Video Consults\nFrom Comfort of\n',
      titleAccent: 'Your Own Home.',
      accentColor: const Color(0xFF0284C7),
      subtitle: 'Live posture check, guided exercises & digital prescriptions.',
      ctaLabel: 'Consult Online',
      cardGradient: const [Color(0xFFEFF6FF), Color(0xFFDCEEFF)],
      borderColor: const Color(0xFFBAE6FD),
      ctaGradient: const [Color(0xFF0284C7), Color(0xFF0891B2)],
      glowColor: const Color(0x2E0284C7),
      imageAsset: 'assets/images/banner_telehealth_3d.png',
      onTap: (context, ref) {
        ref
            .read(doctorFilterProvider.notifier)
            .update((s) => s.copyWith(mode: 'online'));
        context.push('/doctors');
      },
    ),
    _ShowcaseSlideData(
      badge: 'FAST-TRACK RECOVERY',
      badgeIcon: LucideIcons.activity,
      badgeBg: const Color(0xFFCCFBF1),
      badgeTextColor: const Color(0xFF0F766E),
      titlePrefix: 'Specialized Rehab\nfor Sports &\n',
      titleAccent: 'Joint Recovery.',
      accentColor: const Color(0xFF0F766E),
      subtitle: 'Structured recovery plans for ACL, knee & shoulder injuries.',
      ctaLabel: 'Explore Rehab',
      cardGradient: const [Color(0xFFF0FDFA), Color(0xFFD8F9F3)],
      borderColor: const Color(0xFF99F6E4),
      ctaGradient: const [Color(0xFF0F766E), Color(0xFF0891B2)],
      glowColor: const Color(0x2E0F766E),
      imageAsset: 'assets/images/banner_rehab_3d.png',
      onTap: (context, _) => context.push('/conditions'),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _configureAutoSlide();
  }

  void _configureAutoSlide() {
    _autoSlideTimer?.cancel();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    bool isTest = false;
    try {
      isTest = Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      isTest = false;
    }

    if (disableAnimations || isTest) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = (_currentIndex + 1) % _slides.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 385;
    final cardHeight = isCompact ? 214.0 : 208.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: cardHeight,
          child: PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            itemCount: _slides.length,
            onPageChanged: (index) {
              if (_currentIndex != index) {
                setState(() => _currentIndex = index);
              }
            },
            itemBuilder: (context, index) {
              final slide = _slides[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: _ShowcaseSlideCard(
                  slide: slide,
                  isCompact: isCompact,
                  onTap: () => slide.onTap(context, ref),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_slides.length, (index) {
            final isActive = index == _currentIndex;
            return GestureDetector(
              onTap: () {
                _pageController.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: isActive ? 22 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFF0891B2)
                      : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _ShowcaseSlideCard extends StatelessWidget {
  final _ShowcaseSlideData slide;
  final bool isCompact;
  final VoidCallback onTap;

  const _ShowcaseSlideCard({
    required this.slide,
    required this.isCompact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rightOffset = isCompact ? 114.0 : 138.0;
    final artWidth = isCompact ? 124.0 : 148.0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: slide.cardGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: slide.borderColor, width: 1.1),
          boxShadow: [
            BoxShadow(
              color: slide.glowColor.withValues(alpha: 0.12),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: Stack(
            children: [
              // Decorative soft radial highlight behind artwork
              Positioned(
                right: -18,
                bottom: -24,
                child: Container(
                  width: artWidth + 32,
                  height: artWidth + 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
              ),

              // Left Text & CTA Action
              Positioned(
                left: isCompact ? 14 : 18,
                top: isCompact ? 12 : 14,
                bottom: isCompact ? 12 : 14,
                right: rightOffset,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: slide.badgeBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  slide.badgeIcon,
                                  size: 10.5,
                                  color: slide.badgeTextColor,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    slide.badge,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                      color: slide.badgeTextColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: isCompact ? 5 : 6),
                          Flexible(
                            child: RichText(
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                text: slide.titlePrefix,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: isCompact ? 14.5 : 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0F172A),
                                  height: 1.18,
                                  letterSpacing: -0.3,
                                ),
                                children: [
                                  TextSpan(
                                    text: slide.titleAccent,
                                    style: GoogleFonts.plusJakartaSans(
                                      color: slide.accentColor,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: isCompact ? 3 : 4),
                          Text(
                            slide.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: isCompact ? 10.5 : 11.2,
                              color: const Color(0xFF475569),
                              height: 1.28,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 11 : 13,
                        vertical: isCompact ? 6.5 : 7.5,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: slide.ctaGradient),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: slide.glowColor,
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              slide.ctaLabel,
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: isCompact ? 11 : 12,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              LucideIcons.arrowRight,
                              size: 13.5,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Right 3D Illustration
              Positioned(
                right: 2,
                bottom: 0,
                top: 6,
                width: artWidth,
                child: Image.asset(
                  slide.imageAsset,
                  cacheWidth: 420,
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomRight,
                  errorBuilder: (context, error, stackTrace) => Center(
                    child: Icon(
                      slide.badgeIcon,
                      size: 48,
                      color: slide.accentColor.withValues(alpha: 0.35),
                    ),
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

/// Dedicated Home Caretaker & Assisted Nursing Showcase Section on [HomeScreen].
/// Includes quick-select pills for Caretaker, Nursing, Occupational & Speech Therapy.
class CaretakerShowcaseSection extends StatelessWidget {
  const CaretakerShowcaseSection({super.key});

  void _openCaretaker(BuildContext context, [String? service]) {
    if (service != null && service.isNotEmpty) {
      context.push('/caretaker?service=${Uri.encodeComponent(service)}');
    } else {
      context.push('/caretaker');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 385;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Home Caretaker & Nursing',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                onTap: () => _openCaretaker(context),
                borderRadius: BorderRadius.circular(8),
                child: const Text(
                  'Inquire Now',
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
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF0F172A),
                Color(0xFF115E59),
                Color(0xFF0E7490),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x290E7490),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Visual Showcase Hero Area
                InkWell(
                  onTap: () => _openCaretaker(context, 'Caretaker'),
                  child: Stack(
                    children: [
                      // Soft mint ambient orb behind 3D nurse & elder illustration
                      Positioned(
                        right: -20,
                        top: -16,
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF2DD4BF).withValues(alpha: 0.16),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          isCompact ? 16 : 18,
                          isCompact ? 16 : 18,
                          isCompact ? 112 : 132,
                          isCompact ? 14 : 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    LucideIcons.shieldCheck,
                                    size: 12,
                                    color: Color(0xFF5EEAD4),
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      'POLICE-VERIFIED CARE TEAM',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                        color: const Color(0xFFCCFBF1),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Dedicated Caretakers &\nHome Nursing Support',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: isCompact ? 16 : 17.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.2,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '12/24-hr trained attendants for elderly, bedridden & post-surgery care. Free clinical assessment callback in 2 hrs.',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: isCompact ? 11 : 11.8,
                                color: const Color(0xFFD1FAE5),
                                height: 1.38,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x26000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Request Caretaker Callback',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF0F766E),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    const Icon(
                                      LucideIcons.arrowRight,
                                      size: 13.5,
                                      color: Color(0xFF0F766E),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 4,
                        bottom: 0,
                        top: 10,
                        width: isCompact ? 106 : 126,
                        child: Image.asset(
                          'assets/images/banner_caretaker_3d.png',
                          cacheWidth: 380,
                          fit: BoxFit.contain,
                          alignment: Alignment.bottomRight,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(
                            child: Icon(
                              LucideIcons.heartHandshake,
                              size: 46,
                              color: Color(0xFF5EEAD4),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.12),
                ),

                // Quick-Select Service Strip (Caretaker, Nursing, OT, Speech)
                Container(
                  color: Colors.black.withValues(alpha: 0.16),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        for (var i = 0;
                            i < CaretakerScreen.serviceOptions.length;
                            i++) ...[
                          FluidPressable(
                            onTap: () => _openCaretaker(
                              context,
                              CaretakerScreen.serviceOptions[i].value,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.11),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.18),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    CaretakerScreen.serviceOptions[i].icon,
                                    size: 13.5,
                                    color: const Color(0xFF5EEAD4),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    CaretakerScreen.serviceOptions[i].label,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    LucideIcons.chevronRight,
                                    size: 12,
                                    color: Color(0xFF99F6E4),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (i < CaretakerScreen.serviceOptions.length - 1)
                            const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Compact, high-visibility Caretaker Inquiry Banner for [BookingMenuScreen].
class CaretakerBookingBanner extends StatelessWidget {
  final EdgeInsetsGeometry margin;

  const CaretakerBookingBanner({
    super.key,
    this.margin = const EdgeInsets.only(bottom: 14),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: FluidPressable(
        onTap: () => context.push('/caretaker'),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFECFDF5), Color(0xFFE0F2FE)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFA7F3D0), width: 1.1),
            boxShadow: const [
              BoxShadow(
                color: Color(0x120D9488),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD1FAE5)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.asset(
                    'assets/images/banner_caretaker_3d.png',
                    cacheWidth: 180,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      LucideIcons.heartHandshake,
                      color: Color(0xFF059669),
                      size: 24,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '24/7 HOME CARE',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF047857),
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Need a Home Caretaker or Nurse?',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Verified elderly attendants, nursing, OT & speech care',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 11.2,
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF059669), Color(0xFF0891B2)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Inquire',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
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
