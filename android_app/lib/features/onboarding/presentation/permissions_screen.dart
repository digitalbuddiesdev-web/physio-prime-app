import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/services/onboarding_service.dart';
import '../../../core/widgets/fluid_pressable.dart';

/// Clinical, trustworthy Permissions onboarding screen for first-time users.
/// Requests essential permissions for physiotherapy care: Location, Camera,
/// Microphone, and Notifications.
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

class _PermissionsScreenState extends ConsumerState<PermissionsScreen>
    with WidgetsBindingObserver {
  late Map<Permission, PermissionStatus> _statuses;
  bool _isLoading = true;
  bool _isRequestingAll = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.initialStatuses != null) {
      _statuses = Map.of(widget.initialStatuses!);
      _isLoading = false;
    } else {
      _statuses = {
        Permission.locationWhenInUse: PermissionStatus.denied,
        Permission.camera: PermissionStatus.denied,
        Permission.microphone: PermissionStatus.denied,
        Permission.notification: PermissionStatus.denied,
      };
      _checkStatuses();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkStatuses();
    }
  }

  Future<void> _checkStatuses() async {
    try {
      final loc = await Permission.locationWhenInUse.status;
      final cam = await Permission.camera.status;
      final mic = await Permission.microphone.status;
      final notif = await Permission.notification.status;

      if (mounted) {
        setState(() {
          _statuses = {
            Permission.locationWhenInUse: loc,
            Permission.camera: cam,
            Permission.microphone: mic,
            Permission.notification: notif,
          };
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _requestSingle(Permission permission) async {
    final status = _statuses[permission];
    if (status != null && (status.isPermanentlyDenied || status.isRestricted)) {
      await openAppSettings();
      return;
    }

    try {
      final res = await permission.request();
      if (mounted) {
        setState(() {
          _statuses[permission] = res;
        });
      }
    } catch (_) {}
  }

  Future<void> _requestAllAndContinue() async {
    if (_isRequestingAll) return;
    setState(() => _isRequestingAll = true);

    try {
      final permissionsToRequest = <Permission>[];
      for (final entry in _statuses.entries) {
        if (!entry.value.isGranted && !entry.value.isLimited) {
          permissionsToRequest.add(entry.key);
        }
      }

      if (permissionsToRequest.isNotEmpty) {
        final results = await permissionsToRequest.request();
        if (mounted) {
          setState(() {
            _statuses.addAll(results);
          });
        }
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isRequestingAll = false);
        _completeAndProceed();
      }
    }
  }

  Future<void> _completeAndProceed() async {
    await ref.read(onboardingServiceProvider).setPermissionsCompleted(true);
    if (!mounted) return;

    final target = widget.targetLocation;
    if (target != null &&
        target.isNotEmpty &&
        target != '/splash' &&
        target != '/permissions') {
      context.go(target);
    } else {
      context.go('/?tour=true');
    }
  }

  bool get _allGranted =>
      _statuses.values.every((s) => s.isGranted || s.isLimited);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: _completeAndProceed,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF64748B),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: const Text(
              'Skip for now',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF0891B2),
                  strokeWidth: 2.5,
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Icon Cluster
                          Center(
                            child: Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFE0F2FE), Color(0xFFCCFBF1)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF99F6E4),
                                  width: 1.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x140891B2),
                                    blurRadius: 16,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                LucideIcons.shieldCheck,
                                color: Color(0xFF0891B2),
                                size: 34,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Heading & Description
                          const Center(
                            child: Text(
                              'Permissions for Your Care',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'To provide verified clinic bookings, doorstep visit dispatch, and encrypted video consultations, PhysioPrime requires a few permissions.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: Color(0xFF64748B),
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Permission Cards List
                          _PermissionCard(
                            icon: LucideIcons.mapPin,
                            iconBgColor: const Color(0xFFE0F2FE),
                            iconColor: const Color(0xFF0284C7),
                            title: 'Location Access',
                            subtitle:
                                'Locates verified physiotherapists and calculates accurate arrival time for home visits in Nagpur.',
                            status: _statuses[Permission.locationWhenInUse] ??
                                PermissionStatus.denied,
                            onRequest: () =>
                                _requestSingle(Permission.locationWhenInUse),
                          ),
                          const SizedBox(height: 12),

                          _PermissionCard(
                            icon: LucideIcons.camera,
                            iconBgColor: const Color(0xFFCCFBF1),
                            iconColor: const Color(0xFF0D9488),
                            title: 'Camera Access',
                            subtitle:
                                'Used during HD teleconsultations for posture screening, movement evaluation, and exercise feedback.',
                            status: _statuses[Permission.camera] ??
                                PermissionStatus.denied,
                            onRequest: () =>
                                _requestSingle(Permission.camera),
                          ),
                          const SizedBox(height: 12),

                          _PermissionCard(
                            icon: LucideIcons.mic,
                            iconBgColor: const Color(0xFFF3E8FF),
                            iconColor: const Color(0xFF9333EA),
                            title: 'Microphone Access',
                            subtitle:
                                'Allows crystal-clear two-way audio between you and your physiotherapist during virtual sessions.',
                            status: _statuses[Permission.microphone] ??
                                PermissionStatus.denied,
                            onRequest: () =>
                                _requestSingle(Permission.microphone),
                          ),
                          const SizedBox(height: 12),

                          _PermissionCard(
                            icon: LucideIcons.bell,
                            iconBgColor: const Color(0xFFFEF3C7),
                            iconColor: const Color(0xFFD97706),
                            title: 'Notifications',
                            subtitle:
                                'Receive real-time appointment confirmations, therapist arrival updates, and digital exercise prescriptions.',
                            status: _statuses[Permission.notification] ??
                                PermissionStatus.denied,
                            onRequest: () =>
                                _requestSingle(Permission.notification),
                          ),
                          const SizedBox(height: 12),

                          // Privacy Guarantee Note
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  LucideIcons.lock,
                                  size: 15,
                                  color: Color(0xFF64748B),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Your medical and personal data is encrypted end-to-end and strictly protected under clinical privacy regulations.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF64748B),
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Action Strip
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Color(0xFFF1F5F9)),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x0A0F172A),
                          blurRadius: 10,
                          offset: Offset(0, -3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FluidPressable(
                          onTap: _isRequestingAll
                              ? null
                              : (_allGranted
                                  ? _completeAndProceed
                                  : _requestAllAndContinue),
                          child: Container(
                            height: 50,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF14B8A6), Color(0xFF0891B2)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(25),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x330891B2),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: _isRequestingAll
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _allGranted
                                            ? 'Continue to PhysioPrime'
                                            : 'Grant Permissions & Continue',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        LucideIcons.arrowRight,
                                        color: Colors.white,
                                        size: 18,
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
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final String title;
  final String subtitle;
  final PermissionStatus status;
  final VoidCallback onRequest;

  const _PermissionCard({
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.onRequest,
  });

  @override
  Widget build(BuildContext context) {
    final isGranted = status.isGranted || status.isLimited;
    final isPermanent = status.isPermanentlyDenied || status.isRestricted;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isGranted ? const Color(0xFFCCFBF1) : const Color(0xFFF1F5F9),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Icon Box
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Action Pill / Button
          if (isGranted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF86EFAC)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    LucideIcons.check,
                    size: 13,
                    color: Color(0xFF16A34A),
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Allowed',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ],
              ),
            )
          else if (isPermanent)
            InkWell(
              onTap: onRequest,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: const Text(
                  'Settings',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            )
          else
            InkWell(
              onTap: onRequest,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF14B8A6), Color(0xFF0891B2)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x260891B2),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: const Text(
                  'Allow',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
