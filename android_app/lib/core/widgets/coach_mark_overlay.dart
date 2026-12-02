import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Configuration for an individual spotlight step in the coach marks tour.
class CoachMarkStep {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData? icon;
  final BorderRadius borderRadius;
  final EdgeInsets padding;

  const CoachMarkStep({
    required this.targetKey,
    required this.title,
    required this.description,
    this.icon,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.padding = const EdgeInsets.all(6),
  });
}

/// Controller to trigger, navigate, and dismiss feature coach marks tour.
class CoachMarksController {
  static OverlayEntry? _currentOverlay;

  /// Display the coach marks tour over the given context.
  static void show({
    required BuildContext context,
    required List<CoachMarkStep> steps,
    VoidCallback? onComplete,
    VoidCallback? onSkip,
  }) {
    if (steps.isEmpty) return;
    dismiss();

    final overlayState = Overlay.maybeOf(context, rootOverlay: true);
    if (overlayState == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _CoachMarksOverlayView(
        steps: steps,
        onComplete: () {
          dismiss();
          onComplete?.call();
        },
        onSkip: () {
          dismiss();
          onSkip?.call();
        },
      ),
    );

    _currentOverlay = entry;
    overlayState.insert(entry);
  }

  /// Dismiss active coach marks tour if visible.
  static void dismiss() {
    _currentOverlay?.remove();
    _currentOverlay = null;
  }

  static bool get isShowing => _currentOverlay != null;
}

class _CoachMarksOverlayView extends StatefulWidget {
  final List<CoachMarkStep> steps;
  final VoidCallback onComplete;
  final VoidCallback onSkip;

  const _CoachMarksOverlayView({
    required this.steps,
    required this.onComplete,
    required this.onSkip,
  });

  @override
  State<_CoachMarksOverlayView> createState() => _CoachMarksOverlayViewState();
}

class _CoachMarksOverlayViewState extends State<_CoachMarksOverlayView>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _pulseAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeInOut,
      ),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _scrollToStep(int index) async {
    final step = widget.steps[index];
    final targetContext = step.targetKey.currentContext;
    if (targetContext != null) {
      try {
        await Scrollable.ensureVisible(
          targetContext,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: 0.25,
        );
      } catch (_) {}
    }
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _next() async {
    if (_currentIndex < widget.steps.length - 1) {
      final nextIndex = _currentIndex + 1;
      await _scrollToStep(nextIndex);
      if (!mounted) return;
      setState(() {
        _currentIndex = nextIndex;
      });
      _animController.forward(from: 0.0);
    } else {
      widget.onComplete();
    }
  }

  Future<void> _back() async {
    if (_currentIndex > 0) {
      final prevIndex = _currentIndex - 1;
      await _scrollToStep(prevIndex);
      if (!mounted) return;
      setState(() {
        _currentIndex = prevIndex;
      });
      _animController.forward(from: 0.0);
    }
  }

  Rect? _getTargetRect() {
    try {
      final step = widget.steps[_currentIndex];
      final targetContext = step.targetKey.currentContext;
      if (targetContext == null) return null;

      final renderBox = targetContext.findRenderObject() as RenderBox?;
      if (renderBox == null || !renderBox.hasSize || !renderBox.attached) return null;

      final translation = renderBox.localToGlobal(Offset.zero);
      final size = renderBox.size;
      final baseRect = translation & size;

      final r = Rect.fromLTRB(
        baseRect.left - step.padding.left,
        baseRect.top - step.padding.top,
        baseRect.right + step.padding.right,
        baseRect.bottom + step.padding.bottom,
      );
      if (!r.isFinite || r.isEmpty) return null;
      return r;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_currentIndex];
    final mediaQuery = MediaQuery.of(context);
    final screenSize = mediaQuery.size;
    final targetRect = _getTargetRect();

    // Determine tooltip position (above or below target) with zero overlap
    const estimatedTooltipHeight = 206.0;
    const tooltipGap = 16.0;
    final topSafePadding = mediaQuery.padding.top + 16;
    final bottomSafePadding = math.max(
      topSafePadding,
      screenSize.height - mediaQuery.padding.bottom - estimatedTooltipHeight - 16,
    );

    double tooltipTop;
    if (targetRect != null) {
      final spaceBelow =
          (screenSize.height - mediaQuery.padding.bottom - 16) - targetRect.bottom;
      final spaceAbove = targetRect.top - topSafePadding;

      if (spaceBelow >= estimatedTooltipHeight + tooltipGap) {
        // Enough room below target
        tooltipTop = targetRect.bottom + tooltipGap;
      } else if (spaceAbove >= estimatedTooltipHeight + tooltipGap) {
        // Enough room above target
        tooltipTop = targetRect.top - estimatedTooltipHeight - tooltipGap;
      } else if (spaceBelow >= spaceAbove) {
        tooltipTop = (targetRect.bottom + tooltipGap).clamp(topSafePadding, bottomSafePadding);
      } else {
        tooltipTop = (targetRect.top - estimatedTooltipHeight - tooltipGap)
            .clamp(topSafePadding, bottomSafePadding);
      }
    } else {
      tooltipTop = (screenSize.height * 0.35).clamp(topSafePadding, bottomSafePadding);
    }

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Semi-transparent Dim Background with Spotlight Cutout
          Positioned.fill(
            child: GestureDetector(
              onTap: () {}, // Absorb taps so background isn't accidentally clicked
              behavior: HitTestBehavior.opaque,
              child: AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _SpotlightPainter(
                      targetRect: targetRect,
                      borderRadius: step.borderRadius,
                      pulseValue: _pulseAnimation.value,
                    ),
                  );
                },
              ),
            ),
          ),

          // High-End Tooltip Card
          Positioned(
            left: 20,
            right: 20,
            top: tooltipTop,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: _CoachMarkCard(
                step: step,
                stepNumber: _currentIndex + 1,
                totalSteps: widget.steps.length,
                onNext: _next,
                onBack: _currentIndex > 0 ? _back : null,
                onSkip: widget.onSkip,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Rect? targetRect;
  final BorderRadius borderRadius;
  final double pulseValue;

  _SpotlightPainter({
    required this.targetRect,
    required this.borderRadius,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final layerRect = Offset.zero & size;
    canvas.saveLayer(layerRect, Paint());

    // Dim Background Scrim (80% opacity dark slate/navy)
    final scrimPaint = Paint()..color = const Color(0xC709111E);
    canvas.drawRect(layerRect, scrimPaint);

    if (targetRect != null && targetRect!.isFinite && !targetRect!.isEmpty) {
      final rrect = borderRadius.toRRect(targetRect!);

      // Cutout Hole
      final cutoutPaint = Paint()..blendMode = BlendMode.clear;
      canvas.drawRRect(rrect, cutoutPaint);

      // Glowing Pulse Border around cutout
      final borderPaint = Paint()
        ..color = const Color(0xFF0891B2).withValues(alpha: 0.55 + 0.35 * pulseValue)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      canvas.drawRRect(rrect, borderPaint);

      // Soft outer halo glow
      final haloPaint = Paint()
        ..color = const Color(0xFF14B8A6).withValues(alpha: 0.20 * pulseValue)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0;
      canvas.drawRRect(rrect, haloPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.pulseValue != pulseValue;
  }
}

class _CoachMarkCard extends StatelessWidget {
  final CoachMarkStep step;
  final int stepNumber;
  final int totalSteps;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final VoidCallback onSkip;

  const _CoachMarkCard({
    required this.step,
    required this.stepNumber,
    required this.totalSteps,
    required this.onNext,
    required this.onBack,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final isLastStep = stepNumber == totalSteps;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
          BoxShadow(
            color: Color(0x140891B2),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step Counter & Progress Dots
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (step.icon != null) ...[
                      Icon(
                        step.icon,
                        size: 13,
                        color: const Color(0xFF0284C7),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      'STEP $stepNumber OF $totalSteps',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0284C7),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),

              // Progress Indicator Dots
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(totalSteps, (index) {
                  final isActive = index == (stepNumber - 1);
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(left: 4),
                    width: isActive ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFF0891B2)
                          : const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Title
          Text(
            step.title,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),

          // Description
          Text(
            step.description,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF475569),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Skip Button
              TextButton(
                onPressed: onSkip,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF64748B),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Skip Tour',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              // Back & Next Buttons
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onBack != null) ...[
                    OutlinedButton(
                      onPressed: onBack,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF475569),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Back',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],

                  ElevatedButton(
                    onPressed: onNext,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0891B2),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isLastStep ? 'Got it!' : 'Next',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          isLastStep ? LucideIcons.check : LucideIcons.chevronRight,
                          size: 14,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
