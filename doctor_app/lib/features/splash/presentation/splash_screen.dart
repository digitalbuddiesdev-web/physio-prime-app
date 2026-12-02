import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/router_state.dart';
import '../../../core/services/onboarding_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/doctor_auth_provider.dart';

/// Minimalist, Apple-grade Launch & Loading Screen for PhysioPrime Doctor.
/// Features choreographed multi-stage entrance motion:
/// 1. Spring pop-in of the logo badge
/// 2. Concentric pulsing clinical-teal radial glow rings
/// 3. Diagonal specular shimmer sweep across the logo card
/// 4. Staggered upward reveal of the "PhysioPrime" wordmark + "DOCTOR PORTAL" pill
class SplashScreen extends ConsumerStatefulWidget {
  final String? targetLocation;
  final Duration minDuration;
  final bool autoNavigate;

  const SplashScreen({
    super.key,
    this.targetLocation,
    this.minDuration = const Duration(milliseconds: 1600),
    this.autoNavigate = true,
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
  bool _animationCompleted = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: widget.minDuration,
    );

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

    _ringExpandAnimation = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.08, 1.0, curve: Curves.easeOutCubic),
    );

    _shimmerSweepAnimation = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.28, 0.82, curve: Curves.easeInOutCubic),
    );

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
      _maxSafetyTimer = Timer(const Duration(milliseconds: 3500), () {
        if (mounted && !_hasNavigated) {
          _animationCompleted = true;
          _attemptNavigation();
        }
      });
    }
  }

  Future<void> _attemptNavigation() async {
    if (!widget.autoNavigate || _hasNavigated || !mounted) return;
    if (!_animationCompleted) return;

    _hasNavigated = true;
    _maxSafetyTimer?.cancel();
    await ref.read(doctorAuthProvider.notifier).initialSessionReady.timeout(
          const Duration(seconds: 3),
          onTimeout: () {},
        );
    markAppInitialized();

    final onboarding = ref.read(onboardingServiceProvider);
    final hasCompletedPerms = await onboarding.hasCompletedPermissions();
    if (!mounted) return;

    if (!hasCompletedPerms) {
      context.go('/permissions');
      return;
    }

    final auth = ref.read(doctorAuthProvider);
    if (auth.isAuthenticated) {
      context.go('/');
    } else {
      context.go('/login');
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
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: AnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            final logoOpacity =
                disableAnimations ? 1.0 : _logoFadeAnimation.value;
            final logoScale =
                disableAnimations ? 1.0 : _logoScaleAnimation.value;
            final ringProgress =
                disableAnimations ? 0.0 : _ringExpandAnimation.value;
            final shimmerProgress =
                disableAnimations ? 1.0 : _shimmerSweepAnimation.value;
            final titleOpacity =
                disableAnimations ? 1.0 : _titleFadeAnimation.value;
            final titleOffset =
                disableAnimations ? Offset.zero : _titleSlideAnimation.value;
            final breatheWave = disableAnimations
                ? 0.0
                : math.sin(_animController.value * math.pi);

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 148,
                  height: 148,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (!disableAnimations && ringProgress > 0.0)
                        Transform.scale(
                          scale: 0.75 + (ringProgress * 0.72),
                          child: Opacity(
                            opacity:
                                ((1.0 - ringProgress) * 0.45).clamp(0.0, 1.0),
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
                                    const Color(0xFF0891B2)
                                        .withValues(alpha: 0.14),
                                    const Color(0xFF14B8A6)
                                        .withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (!disableAnimations)
                        Transform.scale(
                          scale: 0.88 + (breatheWave * 0.16),
                          child: Opacity(
                            opacity:
                                (0.18 + (breatheWave * 0.22)).clamp(0.0, 1.0),
                            child: Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    const Color(0xFF0D9488)
                                        .withValues(alpha: 0.26),
                                    const Color(0xFF0891B2)
                                        .withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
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
                                                  Colors.white
                                                      .withValues(alpha: 0.0),
                                                  const Color(0xFFE0F2FE)
                                                      .withValues(alpha: 0.42),
                                                  Colors.white
                                                      .withValues(alpha: 0.0),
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
                Opacity(
                  opacity: titleOpacity,
                  child: FractionalTranslation(
                    translation: titleOffset,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RichText(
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
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2FE),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFBAE6FD),
                            ),
                          ),
                          child: const Text(
                            'DOCTOR PORTAL',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0369A1),
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ],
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
