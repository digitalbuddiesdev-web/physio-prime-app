import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jitsi_meet_flutter_sdk/jitsi_meet_flutter_sdk.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../../auth/providers/doctor_auth_provider.dart';
import '../data/doctor_repository.dart';
import '../providers/doctor_portal_providers.dart';

class DoctorVideoCallScreen extends ConsumerStatefulWidget {
  final String bookingId;
  final String? patientName;

  const DoctorVideoCallScreen({
    super.key,
    required this.bookingId,
    this.patientName,
  });

  @override
  ConsumerState<DoctorVideoCallScreen> createState() =>
      _DoctorVideoCallScreenState();
}

class _DoctorVideoCallScreenState extends ConsumerState<DoctorVideoCallScreen> {
  final JitsiMeet _jitsi = JitsiMeet();
  bool _loading = true;
  bool _inCall = false;
  String? _jwt;
  String? _roomName;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareSession());
  }

  Future<void> _prepareSession() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final perms =
          await [Permission.camera, Permission.microphone].request();
      final granted =
          perms.values.every((s) => s.isGranted || s.isLimited);
      if (!granted) {
        setState(() {
          _error =
              'Camera and microphone permissions are required to host video consultations.';
          _loading = false;
        });
        return;
      }

      final session = await ref
          .read(doctorRepositoryProvider)
          .fetchVideoSession(widget.bookingId);
      setState(() {
        _jwt = session['jwt'];
        _roomName = session['roomName'];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiException.from(e).message;
        _loading = false;
      });
    }
  }

  Future<void> _joinCall() async {
    if (_jwt == null || _roomName == null) return;
    final user = ref.read(doctorAuthProvider).user;
    final options = JitsiMeetConferenceOptions(
      serverURL: 'https://8x8.vc',
      room: _roomName!,
      token: _jwt,
      configOverrides: {
        'startWithAudioMuted': false,
        'startWithVideoMuted': false,
        'prejoinPageEnabled': false,
        'subject': 'Consultation with ${widget.patientName ?? 'Patient'}',
        'disableInviteFunctions': true,
      },
      featureFlags: {
        'welcomepage.enabled': false,
        'invite.enabled': false,
        'prejoinpage.enabled': false,
        'pip.enabled': true,
      },
      userInfo: JitsiMeetUserInfo(
        displayName: user?.name ?? 'Doctor',
        email: user?.email,
      ),
    );

    setState(() => _inCall = true);
    await _jitsi.join(
      options,
      JitsiMeetEventListener(
        conferenceTerminated: (_, _) => _onCallEnded(),
        readyToClose: _onCallEnded,
      ),
    );
  }

  Future<void> _onCallEnded() async {
    if (!mounted) return;
    setState(() => _inCall = false);
    try {
      await ref
          .read(doctorRepositoryProvider)
          .finalizeVideoSession(widget.bookingId);
      ref.invalidate(doctorAppointmentsProvider);
      ref.invalidate(todayDoctorAppointmentsProvider);
    } catch (_) {}
    if (mounted) {
      context.canPop()
          ? context.pop()
          : context.go('/appointment/${Uri.encodeComponent(widget.bookingId)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: FrostedGlassAppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: _inCall
              ? null
              : () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Doctor Video Consultation'),
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _loading
                ? const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Color(0xFF0891B2)),
                      SizedBox(height: 16),
                      Text('Preparing encrypted JaaS moderator room...'),
                    ],
                  )
                : _error != null
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            LucideIcons.alertCircle,
                            size: 44,
                            color: Color(0xFFDC2626),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton(
                            onPressed: _prepareSession,
                            child: const Text('Try Again'),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 84,
                            height: 84,
                            decoration: const BoxDecoration(
                              color: Color(0xFFCCFBF1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              LucideIcons.video,
                              size: 38,
                              color: Color(0xFF0D9488),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Ready to Join ${widget.patientName ?? 'Patient'}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'You are joining with JaaS Moderator privileges. Ending the call will automatically mark the consultation completed.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0891B2),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _joinCall,
                              icon: const Icon(LucideIcons.video, size: 18),
                              label: const Text(
                                'Start Video Consultation Now',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ),
          ),
        ),
      ),
    );
  }
}
