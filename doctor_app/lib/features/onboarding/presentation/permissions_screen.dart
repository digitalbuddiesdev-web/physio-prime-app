import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/services/onboarding_service.dart';
import '../../../core/widgets/fluid_pressable.dart';
import '../../auth/providers/doctor_auth_provider.dart';

class PermissionsScreen extends ConsumerStatefulWidget {
  final String? targetLocation;
  final Map<Permission, PermissionStatus>? initialStatuses;

  const PermissionsScreen({
    super.key,
    this.targetLocation,
    this.initialStatuses,
  });

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen> {
  Map<Permission, PermissionStatus> _statuses = {};
  bool _isRequesting = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialStatuses != null) {
      _statuses = Map.from(widget.initialStatuses!);
    } else {
      _refreshStatuses();
    }
  }

  Future<void> _refreshStatuses() async {
    try {
      final loc = await Permission.locationWhenInUse.status;
      final cam = await Permission.camera.status;
      final mic = await Permission.microphone.status;
      final notif = await Permission.notification.status;
      if (!mounted) return;
      setState(() {
        _statuses = {
          Permission.locationWhenInUse: loc,
          Permission.camera: cam,
          Permission.microphone: mic,
          Permission.notification: notif,
        };
      });
    } catch (_) {}
  }

  Future<void> _requestSingle(Permission permission) async {
    if (widget.initialStatuses != null) {
      setState(() {
        _statuses[permission] = PermissionStatus.granted;
      });
      return;
    }
    try {
      final status = await permission.request();
      if (!mounted) return;
      setState(() {
        _statuses[permission] = status;
      });
    } catch (_) {}
  }

  Future<void> _grantAllAndContinue() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);
    if (widget.initialStatuses == null) {
      try {
        await [
          Permission.locationWhenInUse,
          Permission.camera,
          Permission.microphone,
          Permission.notification,
        ].request();
      } catch (_) {}
    }
    await _finishOnboarding();
  }

  Future<void> _finishOnboarding() async {
    await ref.read(onboardingServiceProvider).setPermissionsCompleted(true);
    if (!mounted) return;
    final auth = ref.read(doctorAuthProvider);
    if (auth.isAuthenticated) {
      context.go('/');
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/images/pp_monogram.png',
                        height: 28,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 8),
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
                              text: 'Prime ',
                              style: TextStyle(color: Color(0xFF0891B2)),
                            ),
                            TextSpan(
                              text: 'Doctor',
                              style: TextStyle(
                                color: Color(0xFF0D9488),
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: _finishOnboarding,
                    child: const Text(
                      'Skip for now',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0D9488), Color(0xFF0891B2)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x330891B2),
                            blurRadius: 16,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        LucideIcons.stethoscope,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Clinical Practice Permissions',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Enable device access for patient video consultations, instant booking notifications, and service area management.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _buildPermissionCard(
                      icon: LucideIcons.bellRing,
                      title: 'Booking & OTP Alerts',
                      description:
                          'Instant notifications when patients book appointments, request reschedules, or complete payments.',
                      permission: Permission.notification,
                    ),
                    const SizedBox(height: 12),
                    _buildPermissionCard(
                      icon: LucideIcons.video,
                      title: 'Camera Access',
                      description:
                          'Required to conduct live JaaS video consultations and remote physical assessments.',
                      permission: Permission.camera,
                    ),
                    const SizedBox(height: 12),
                    _buildPermissionCard(
                      icon: LucideIcons.mic,
                      title: 'Microphone Access',
                      description:
                          'Required for two-way audio communication during telehealth sessions with patients.',
                      permission: Permission.microphone,
                    ),
                    const SizedBox(height: 12),
                    _buildPermissionCard(
                      icon: LucideIcons.mapPin,
                      title: 'Clinic & Home-Visit Location',
                      description:
                          'Helps configure your service radius and navigate to patient home-visit addresses.',
                      permission: Permission.locationWhenInUse,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: FluidPressable(
                onTap: _isRequesting ? null : _grantAllAndContinue,
                child: Container(
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0D9488), Color(0xFF0891B2)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x3D0891B2),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: _isRequesting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Grant Permissions & Continue',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionCard({
    required IconData icon,
    required String title,
    required String description,
    required Permission permission,
  }) {
    final status = _statuses[permission];
    final isGranted = status != null && (status.isGranted || status.isLimited);

    return InkWell(
      onTap: isGranted ? null : () => _requestSingle(permission),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isGranted
                ? const Color(0xFF0D9488).withValues(alpha: 0.4)
                : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isGranted
                    ? const Color(0xFFCCFBF1)
                    : const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                icon,
                size: 21,
                color: isGranted
                    ? const Color(0xFF0D9488)
                    : const Color(0xFF0891B2),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isGranted
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isGranted ? 'Allowed' : 'Allow',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isGranted
                                ? const Color(0xFF15803D)
                                : const Color(0xFF0891B2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
