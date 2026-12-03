import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/router_state.dart';
import '../../../core/services/onboarding_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../doctors/providers/doctors_provider.dart';
import '../../home/providers/home_provider.dart';

/// Minimalist, Apple-grade Launch & Loading Screen for PhysioPrime.
/// Strictly displays the PhysioPrime logo and the brand name "PhysioPrime",
/// with zero progress bars, badges, or distracting subtext.
/// Features a choreographed multi-stage entrance:
/// 1. Spring pop-in of the logo badge with dynamic elevation
/// 2. Concentric pulsing clinical-teal radial glow rings
/// 3. Diagonal specular shimmer sweep across the logo card
/// 4. Staggered upward reveal of the "PhysioPrime" wordmark
class SplashScreen extends ConsumerStatefulWidget {
  final String? targetLocation;
  final Duration minDuration;
  final bool autoNavigate;
  final bool enableWarmUp;

  const SplashScreen({
    super.key,
    this.targetLocation,
    this.minDuration = const Duration(milliseconds: 1600),
    this.autoNavigate = true,
    this.enableWarmUp = true,
  });

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _logoFadeAnimation;
  late final Animation<double> _logoScaleAnimation;
  late final Animation<double> _ringExpandAnimation;
  late final Animation<double> _shimmerSweepAnimation;
  late final Animation<double> _titleFadeAnimation;
  late final Animation<Offset> _titleSlideAnimation;

  Timer? _maxSafetyTimer;
  bool _warmUpCompleted = false;
  bool _animationCompleted = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: widget.minDuration,
    );

    // Stage 1: Logo fade & spring pop-in (0.0 -> 0.50)
    _logoFadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
    );

    _logoScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.72, end: 1.04)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.04, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 40,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.65),
      ),
    );

    // Stage 2: Concentric radial glow rings pulse outward (0.10 -> 1.0)
    _ringExpandAnimation = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.08, 1.0, curve: Curves.easeOutCubic),
    );

    // Stage 3: Diagonal specular shimmer sweep across the logo card (0.28 -> 0.82)
    _shimmerSweepAnimation = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.28, 0.82, curve: Curves.easeInOutCubic),
    );

    // Stage 4: Staggered wordmark ("PhysioPrime") fade + slide-up reveal (0.22 -> 0.72)
    _titleFadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.22, 0.68, curve: Curves.easeOutCubic),
    );

    _titleSlideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.32),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.22, 0.72, curve: Curves.easeOutCubic),
      ),
    );

    _animController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationCompleted = true;
        _attemptNavigation();
      }
    });

    _animController.forward();

    if (widget.autoNavigate) {
      _maxSafetyTimer = Timer(const Duration(milliseconds: 3800), () {
        if (mounted && !_hasNavigated) {
          _warmUpCompleted = true;
          _animationCompleted = true;
          _attemptNavigation();
        }
      });
    }

    if (widget.enableWarmUp) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startWarmUp();
      });
    } else {
      _warmUpCompleted = true;
    }
  }

  Future<void> _startWarmUp() async {
    try {
      final precacheFuture = Future.wait([
        precacheImage(const AssetImage('assets/images/pp_monogram.png'), context),
        precacheImage(const AssetImage('assets/images/hero_doctor.png'), context),
      ]);

      final providersFuture = Future.wait([
        ref.read(locationsProvider.future),
        ref.read(categoriesProvider.future),
        ref.read(symptomsProvider.future),
        ref.read(homeDoctorsProvider.future),
      ]);

      await Future.wait([precacheFuture, providersFuture]).timeout(
        const Duration(milliseconds: 2600),
        onTimeout: () => [],
      );
    } catch (_) {
      // Gracefully continue even in offline or slow-network environments
    } finally {
      if (mounted) {
        _warmUpCompleted = true;
        _attemptNavigation();
      }
    }
  }

  Future<void> _attemptNavigation() async {
    if (!widget.autoNavigate || _hasNavigated || !mounted) return;
    if (!_animationCompleted || !_warmUpCompleted) return;

    _hasNavigated = true;
    _maxSafetyTimer?.cancel();
    await ref.read(authStateProvider.notifier).initialSessionReady.timeout(
      const Duration(seconds: 3),
      onTimeout: () {},
    );
    markAppInitialized();

    final target = widget.targetLocation;
    final onboarding = ref.read(onboardingServiceProvider);
    final hasCompletedPerms = await onboarding.hasCompletedPermissions();
    final isAuthenticated =
        ref.read(authStateProvider).status == AuthStatus.authenticated;

    if (!mounted) return;

    final hasValidTarget = target != null &&
        target.isNotEmpty &&
        target != '/' &&
        target != '/splash' &&
        target != '/permissions' &&
        target != '/login' &&
        target != '/register';

    if (!isAuthenticated) {
      final fromParam =
          hasValidTarget ? '?from=${Uri.encodeComponent(target)}' : '';
      context.go('/login$fromParam');
    } else if (!hasCompletedPerms) {
      final fromParam =
          hasValidTarget ? '?from=${Uri.encodeComponent(target)}' : '';
      context.go('/permissions$fromParam');
    } else if (hasValidTarget) {
      context.go(target);
    } else {
      context.go('/');
    }
  }

  @override
  void dispose() {
    _maxSafetyTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: AnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            final logoOpacity = disableAnimations ? 1.0 : _logoFadeAnimation.value;
            final logoScale = disableAnimations ? 1.0 : _logoScaleAnimation.value;
            final ringProgress = disableAnimations ? 0.0 : _ringExpandAnimation.value;
            final shimmerProgress = disableAnimations ? 1.0 : _shimmerSweepAnimation.value;
            final titleOpacity = disableAnimations ? 1.0 : _titleFadeAnimation.value;
            final titleOffset = disableAnimations ? Offset.zero : _titleSlideAnimation.value;
            final breatheWave = disableAnimations
                ? 0.0
                : math.sin(_animController.value * math.pi);

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. Logo Stack with Concentric Radial Glow Rings & Shimmer Sweep
                SizedBox(
                  width: 148,
                  height: 148,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer pulsing clinical-teal halo ring
                      if (!disableAnimations && ringProgress > 0.0)
                        Transform.scale(
                          scale: 0.75 + (ringProgress * 0.72),
                          child: Opacity(
                            opacity: ((1.0 - ringProgress) * 0.45).clamp(0.0, 1.0),
                            child: Container(
                              width: 108,
                              height: 108,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF0891B2),
                                  width: 1.5,
                                ),
                                gradient: RadialGradient(
                                  colors: [
                                    const Color(0xFF0891B2).withValues(alpha: 0.14),
                                    const Color(0xFF14B8A6).withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                      // Inner soft ambient glow cushion
                      if (!disableAnimations)
                        Transform.scale(
                          scale: 0.88 + (breatheWave * 0.16),
                          child: Opacity(
                            opacity: (0.18 + (breatheWave * 0.22)).clamp(0.0, 1.0),
                            child: Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    const Color(0xFF0D9488).withValues(alpha: 0.26),
                                    const Color(0xFF0891B2).withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                      // Main PhysioPrime Logo Card with Pop & Shimmer Sweep
                      Opacity(
                        opacity: logoOpacity,
                        child: Transform.scale(
                          scale: logoScale,
                          child: Container(
                            width: 92,
                            height: 92,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: const Color(0xFFE2EFEA),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0891B2).withValues(
                                    alpha: 0.08 + (0.08 * breatheWave),
                                  ),
                                  blurRadius: 24 + (8 * breatheWave),
                                  spreadRadius: 1.5 * breatheWave,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(22.5),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(18),
                                    child: Image.asset(
                                      'assets/images/pp_monogram.png',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  // Specular Diagonal Shimmer Overlay
                                  if (!disableAnimations &&
                                      shimmerProgress > 0.0 &&
                                      shimmerProgress < 1.0)
                                    IgnorePointer(
                                      child: FractionalTranslation(
                                        translation: Offset(
                                          -1.4 + (shimmerProgress * 2.8),
                                          0.0,
                                        ),
                                        child: Transform.rotate(
                                          angle: -0.45,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.centerLeft,
                                                end: Alignment.centerRight,
                                                colors: [
                                                  Colors.white.withValues(alpha: 0.0),
                                                  const Color(0xFFE0F2FE).withValues(alpha: 0.42),
                                                  Colors.white.withValues(alpha: 0.0),
                                                ],
                                                stops: const [0.2, 0.5, 0.8],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                // 2. Staggered Wordmark Reveal ("PhysioPrime")
                Opacity(
                  opacity: titleOpacity,
                  child: FractionalTranslation(
                    translation: titleOffset,
                    child: RichText(
                      text: const TextSpan(
                        text: 'Physio',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.6,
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
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
