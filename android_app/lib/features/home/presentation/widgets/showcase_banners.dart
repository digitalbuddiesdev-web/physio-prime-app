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
    _ShowcaseSlideData(
      badge: 'CLINICAL HOME NURSING',
      badgeIcon: LucideIcons.stethoscope,
      badgeBg: const Color(0xFFE0F2FE),
      badgeTextColor: const Color(0xFF0369A1),
      titlePrefix: 'Certified Nurses\nfor Post-ICU &\n',
      titleAccent: 'Wound Care.',
      accentColor: const Color(0xFF0284C7),
      subtitle: 'Vitals monitoring, IV/injections, catheter & post-op care.',
      ctaLabel: 'Request Nurse',
      cardGradient: const [Color(0xFFF0F9FF), Color(0xFFE0F2FE)],
      borderColor: const Color(0xFFBAE6FD),
      ctaGradient: const [Color(0xFF0284C7), Color(0xFF0D9488)],
      glowColor: const Color(0x2E0284C7),
      imageAsset: 'assets/images/banner_caretaker_3d.png',
      onTap: (context, _) => context.push('/caretaker?service=Nursing%20Care'),
    ),
    _ShowcaseSlideData(
      badge: 'OT & SPEECH REHAB',
      badgeIcon: LucideIcons.handHeart,
      badgeBg: const Color(0xFFEDE9FE),
      badgeTextColor: const Color(0xFF6D28D9),
      titlePrefix: 'Occupational &\nSpeech Therapy\n',
      titleAccent: 'At Your Doorstep.',
      accentColor: const Color(0xFF7C3AED),
      subtitle: 'Fine motor independence, swallowing & neuro-speech rehab.',
      ctaLabel: 'Book Therapy',
      cardGradient: const [Color(0xFFF5F3FF), Color(0xFFEDE9FE)],
      borderColor: const Color(0xFFDDD6FE),
      ctaGradient: const [Color(0xFF7C3AED), Color(0xFF0891B2)],
      glowColor: const Color(0x2E7C3AED),
      imageAsset: 'assets/images/banner_rehab_3d.png',
      onTap: (context, _) =>
          context.push('/caretaker?service=Occupational%20Therapist'),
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

class _ExtraServiceBannerData {
  final String serviceValue;
  final String badge;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final IconData icon;
  final List<Color> gradient;
  final Color accentColor;

  const _ExtraServiceBannerData({
    required this.serviceValue,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.icon,
    required this.gradient,
    required this.accentColor,
  });
}

/// Dedicated Home Caretaker & Extra Services Showcase Carousel on [HomeScreen].
/// Displays swipeable banners for Caretaker, Nursing Care, Occupational Therapy,
/// Speech Therapy, and Post-Op Care, plus quick-select service pills.
class CaretakerShowcaseSection extends StatefulWidget {
  const CaretakerShowcaseSection({super.key});

  @override
  State<CaretakerShowcaseSection> createState() =>
      _CaretakerShowcaseSectionState();
}

class _CaretakerShowcaseSectionState extends State<CaretakerShowcaseSection> {
  late final PageController _controller;
  int _activePage = 0;

  static const List<_ExtraServiceBannerData> _banners = [
    _ExtraServiceBannerData(
      serviceValue: 'Caretaker',
      badge: 'POLICE-VERIFIED CARE TEAM',
      title: 'Dedicated Caretakers &\nHome Nursing Support',
      subtitle:
          '12/24-hr trained attendants for elderly, bedridden & mobility care.',
      ctaLabel: 'Request Caretaker Callback',
      icon: LucideIcons.heartHandshake,
      gradient: [Color(0xFF0F172A), Color(0xFF115E59), Color(0xFF0E7490)],
      accentColor: Color(0xFF5EEAD4),
    ),
    _ExtraServiceBannerData(
      serviceValue: 'Nursing Care',
      badge: 'ICU-TRAINED NURSES',
      title: 'Clinical Home Nursing\n& Post-Op Recovery',
      subtitle:
          'Vitals monitoring, wound dressing, IV therapy & catheter care at home.',
      ctaLabel: 'Book Home Nurse',
      icon: LucideIcons.stethoscope,
      gradient: [Color(0xFF0C4A6E), Color(0xFF0369A1), Color(0xFF0891B2)],
      accentColor: Color(0xFF7DD3FC),
    ),
    _ExtraServiceBannerData(
      serviceValue: 'Occupational Therapist',
      badge: 'DAILY INDEPENDENCE REHAB',
      title: 'Occupational Therapy\nfor Fine Motor & ADL',
      subtitle:
          'Rebuild daily living skills, hand function & post-stroke independence.',
      ctaLabel: 'Book OT Specialist',
      icon: LucideIcons.handHeart,
      gradient: [Color(0xFF312E81), Color(0xFF4338CA), Color(0xFF0891B2)],
      accentColor: Color(0xFFC4B5FD),
    ),
    _ExtraServiceBannerData(
      serviceValue: 'Speech Therapist',
      badge: 'NEURO & SWALLOWING CARE',
      title: 'Speech & Dysphagia\nTherapy at Home',
      subtitle:
          'Personalized voice, language, aphasia & swallowing rehabilitation.',
      ctaLabel: 'Book Speech Therapist',
      icon: LucideIcons.messageCircleHeart,
      gradient: [Color(0xFF064E3B), Color(0xFF047857), Color(0xFF0D9488)],
      accentColor: Color(0xFF6EE7B7),
    ),
    _ExtraServiceBannerData(
      serviceValue: 'Nursing Care',
      badge: '24/7 POST-SURGICAL BUNDLE',
      title: 'Post-Surgery Care\nNurse + Physio Team',
      subtitle:
          'Coordinated hospital-to-home nursing and guided mobility recovery.',
      ctaLabel: 'Inquire Post-Op Care',
      icon: LucideIcons.shieldPlus,
      gradient: [Color(0xFF1E293B), Color(0xFF0F766E), Color(0xFF0284C7)],
      accentColor: Color(0xFF99F6E4),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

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
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Home Care & Extra Services',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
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
        SizedBox(
          height: isCompact ? 186 : 180,
          child: PageView.builder(
            controller: _controller,
            physics: const BouncingScrollPhysics(),
            itemCount: _banners.length,
            onPageChanged: (i) {
              if (_activePage != i) setState(() => _activePage = i);
            },
            itemBuilder: (context, index) {
              final b = _banners[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: FluidPressable(
                  onTap: () => _openCaretaker(context, b.serviceValue),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: b.gradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x240E7490),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -18,
                            top: -16,
                            child: Container(
                              width: 135,
                              height: 135,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: b.accentColor.withValues(alpha: 0.16),
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              isCompact ? 15 : 17,
                              14,
                              isCompact ? 98 : 114,
                              14,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        b.icon,
                                        size: 11.5,
                                        color: b.accentColor,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          b.badge,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.5,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  b.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: isCompact ? 15.5 : 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.18,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                Text(
                                  b.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: isCompact ? 10.8 : 11.4,
                                    color: const Color(0xFFE2E8F0),
                                    height: 1.32,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          b.ctaLabel,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: const Color(0xFF0F172A),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          LucideIcons.arrowRight,
                                          size: 13,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            top: 12,
                            width: isCompact ? 86 : 98,
                            child: index == 0
                                ? Image.asset(
                                    'assets/images/banner_caretaker_3d.png',
                                    cacheWidth: 320,
                                    fit: BoxFit.contain,
                                    alignment: Alignment.bottomRight,
                                    errorBuilder: (_, _, _) => Center(
                                      child: Icon(
                                        b.icon,
                                        size: 42,
                                        color: b.accentColor,
                                      ),
                                    ),
                                  )
                                : Center(
                                    child: Container(
                                      width: 68,
                                      height: 68,
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.14),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: b.accentColor
                                              .withValues(alpha: 0.5),
                                        ),
                                      ),
                                      child: Icon(
                                        b.icon,
                                        size: 30,
                                        color: b.accentColor,
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (i) {
            final active = i == _activePage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 18 : 6,
              height: 5,
              decoration: BoxDecoration(
                color: active
                    ? const Color(0xFF0891B2)
                    : const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        // Quick-Select Service Strip (Caretaker, Nursing, OT, Speech)
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: CaretakerScreen.serviceOptions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final opt = CaretakerScreen.serviceOptions[i];
              return FluidPressable(
                onTap: () => _openCaretaker(context, opt.value),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        opt.icon,
                        size: 13.5,
                        color: const Color(0xFF0891B2),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        opt.label,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        LucideIcons.chevronRight,
                        size: 12,
                        color: Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Compact, high-visibility Caretaker & Extra-Service Inquiry Banner for [BookingMenuScreen].
class CaretakerBookingBanner extends StatelessWidget {
  final EdgeInsetsGeometry margin;
  final String? serviceType;
  final String badge;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final IconData icon;
  final List<Color> gradientColors;
  final Color borderColor;
  final Color badgeBgColor;
  final Color badgeTextColor;

  const CaretakerBookingBanner({
    super.key,
    this.margin = const EdgeInsets.only(bottom: 14),
    this.serviceType,
    this.badge = '24/7 HOME CARE',
    this.title = 'Need a Home Caretaker or Nurse?',
    this.subtitle = 'Verified elderly attendants, nursing, OT & speech care',
    this.ctaLabel = 'Inquire',
    this.icon = LucideIcons.heartHandshake,
    this.gradientColors = const [Color(0xFFECFDF5), Color(0xFFE0F2FE)],
    this.borderColor = const Color(0xFFA7F3D0),
    this.badgeBgColor = const Color(0xFFD1FAE5),
    this.badgeTextColor = const Color(0xFF047857),
  });

  @override
  Widget build(BuildContext context) {
    final target = (serviceType != null && serviceType!.isNotEmpty)
        ? '/caretaker?service=${Uri.encodeComponent(serviceType!)}'
        : '/caretaker';

    return Padding(
      padding: margin,
      child: FluidPressable(
        onTap: () => context.push(target),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 1.1),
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
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: serviceType == null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.asset(
                          'assets/images/banner_caretaker_3d.png',
                          cacheWidth: 180,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (_, _, _) => Icon(
                            icon,
                            color: badgeTextColor,
                            size: 22,
                          ),
                        ),
                      )
                    : Icon(icon, color: badgeTextColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBgColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: badgeTextColor,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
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
                      subtitle,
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
                  gradient: LinearGradient(
                    colors: [badgeTextColor, const Color(0xFF0891B2)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  ctaLabel,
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
