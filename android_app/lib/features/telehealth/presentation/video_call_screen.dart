import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jitsi_meet_flutter_sdk/jitsi_meet_flutter_sdk.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../../../core/widgets/state_views.dart';
import '../../appointments/data/appointments_repository.dart';
import '../../appointments/domain/appointment_model.dart';
import '../../appointments/providers/appointments_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../services/jaas_video_service.dart';

enum _CallPhase { fetchingToken, needsPermission, ready, joining, inCall, disconnected, finalizing, ended, error }

/// Video consultation room. Fetches a backend-signed JaaS token, checks
/// camera/microphone permissions, launches the native Jitsi Meet UI, and
/// finalizes the appointment once when the consultation ends.
class VideoCallScreen extends ConsumerStatefulWidget {
  final String appointmentId;
  final String? doctorName;

  const VideoCallScreen({super.key, required this.appointmentId, this.doctorName});

  @override
  ConsumerState<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends ConsumerState<VideoCallScreen> {
  _CallPhase _phase = _CallPhase.fetchingToken;
  VideoToken? _token;
  Object? _error;
  String? _finalizeError;
  bool _permissionPermanentlyDenied = false;

  bool _joined = false;
  bool _endHandled = false;
  bool _finalized = false;
  bool _finalizing = false;
  bool _endedByDoctor = false;
  bool _checkingRemote = false;
  Timer? _pollTimer;
  AppointmentModel? _completedAppointment;

  late final JaasVideoService _service;

  @override
  void initState() {
    super.initState();
    _service = ref.read(jaasVideoServiceProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    if (_phase == _CallPhase.inCall || _phase == _CallPhase.joining) {
      _service.hangUp();
    }
    super.dispose();
  }

  void _set(_CallPhase phase, {Object? error}) {
    if (!mounted) return;
    setState(() {
      _phase = phase;
      _error = error;
    });
  }

  Future<void> _prepare() async {
    _set(_CallPhase.fetchingToken);
    try {
      final token = await _service.fetchToken(widget.appointmentId);
      JaasVideoService.resolveRoom(token); // validate early
      _token = token;
    } catch (e) {
      _set(_CallPhase.error, error: e);
      return;
    }
    await _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final status = await _service.ensureMediaPermissions();
    if (!mounted) return;
    if (status == MediaPermissionStatus.granted) {
      _set(_CallPhase.ready);
    } else {
      setState(() {
        _permissionPermanentlyDenied = status == MediaPermissionStatus.permanentlyDenied;
        _phase = _CallPhase.needsPermission;
      });
    }
  }

  Future<void> _join() async {
    final token = _token;
    if (token == null || _phase == _CallPhase.joining) return;
    _endHandled = false;
    _set(_CallPhase.joining);

    final user = ref.read(authStateProvider).user;
    final displayName = (user?.fullName?.isNotEmpty ?? false) ? user!.fullName! : (token.identity ?? 'Patient');

    try {
      await _service.join(
        token: token,
        displayName: displayName,
        email: user?.email,
        subject: widget.doctorName == null ? null : 'Consultation with ${widget.doctorName}',
        listener: JitsiMeetEventListener(
          conferenceJoined: (_) {
            _joined = true;
            _set(_CallPhase.inCall);
            _startRemoteCompletionPolling();
          },
          participantLeft: (_) => _checkRemoteCompletion(),
          conferenceTerminated: (_, error) => _onTerminated(error),
          readyToClose: () => _onTerminated(null),
        ),
      );
    } catch (e) {
      _set(_CallPhase.error, error: e);
    }
  }

  void _startRemoteCompletionPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _checkRemoteCompletion(),
    );
  }

  Future<void> _checkRemoteCompletion() async {
    if (!mounted || _phase != _CallPhase.inCall || _endHandled || _checkingRemote) {
      return;
    }
    _checkingRemote = true;
    try {
      final list = await ref.read(appointmentsRepositoryProvider).getAppointments();
      AppointmentModel? match;
      for (final item in list) {
        if (item.id == widget.appointmentId) {
          match = item;
          break;
        }
      }
      if (match != null && match.isCompleted && mounted && !_endHandled) {
        _endedByDoctor = true;
        _completedAppointment = match;
        _pollTimer?.cancel();
        _endHandled = true;
        _finalized = true;
        ref.invalidate(appointmentsProvider);
        await _service.hangUp();
        _set(_CallPhase.ended);
      }
    } catch (_) {
      // Ignore transient polling failures; next tick or termination handles it.
    } finally {
      _checkingRemote = false;
    }
  }

  void _onTerminated(Object? error) {
    _pollTimer?.cancel();
    if (_endHandled || !mounted) return;
    _endHandled = true;

    if (!_joined) {
      _set(
        _CallPhase.error,
        error: error ?? const ApiException('The video room closed before the consultation started.'),
      );
      return;
    }
    if (error != null) {
      // Dropped connection — do not finalize; allow the patient to rejoin.
      _set(_CallPhase.disconnected, error: error);
      return;
    }
    _finalize();
  }

  Future<void> _finalize() async {
    _pollTimer?.cancel();
    if (_finalized || _finalizing) return;
    _finalizing = true;
    if (mounted) {
      setState(() {
        _phase = _CallPhase.finalizing;
        _finalizeError = null;
      });
    }
    try {
      await _service.finalize(widget.appointmentId);
      _finalized = true;
      if (mounted) ref.invalidate(appointmentsProvider);
    } catch (e) {
      final apiErr = ApiException.from(e);
      // If the backend has no dedicated finalize endpoint or returns 404,
      // treat as gracefully completed because room webhooks or doctor side handles closure.
      if (apiErr.isNotFound) {
        _finalized = true;
        _finalizeError = null;
        if (mounted) ref.invalidate(appointmentsProvider);
      } else {
        _finalizeError = apiErr.message;
      }
    }
    if (mounted && _completedAppointment == null) {
      try {
        final list = await ref.read(appointmentsRepositoryProvider).getAppointments();
        for (final item in list) {
          if (item.id == widget.appointmentId) {
            _completedAppointment = item;
            if (item.isCompleted && _finalizeError == null) {
              _endedByDoctor = true;
            }
            break;
          }
        }
      } catch (_) {}
    }
    _finalizing = false;
    _set(_CallPhase.ended);
  }

  Future<void> _leave() async {
    await _service.hangUp();
    // Termination callbacks handle finalization; this covers platforms where
    // no callback fires after a programmatic hang up.
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && !_endHandled && _joined) _onTerminated(null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final busy = _phase == _CallPhase.joining || _phase == _CallPhase.inCall || _phase == _CallPhase.finalizing;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: FrostedGlassAppBar(
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(LucideIcons.arrowLeft),
            onPressed: busy ? null : () => context.canPop() ? context.pop() : context.go('/appointments'),
          ),
          title: const Text('Video Consultation'),
        ),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: KeyedSubtree(key: ValueKey(_phase), child: _buildPhase()),
          ),
        ),
      ),
    );
  }

  Widget _buildPhase() {
    switch (_phase) {
      case _CallPhase.fetchingToken:
        return const LoadingView(message: 'Preparing your secure video room…');
      case _CallPhase.needsPermission:
        return _PermissionView(
          permanentlyDenied: _permissionPermanentlyDenied,
          onRetry: _checkPermissions,
          onOpenSettings: () async {
            await _service.openSettings();
          },
        );
      case _CallPhase.ready:
        return _ReadyView(doctorName: widget.doctorName, onJoin: _join);
      case _CallPhase.joining:
        return const LoadingView(message: 'Connecting to your physiotherapist…');
      case _CallPhase.inCall:
        return _StatusView(
          icon: LucideIcons.video,
          title: 'Consultation in progress',
          message: 'Your video call is open. Return to it from the call window, or end it below.',
          primaryLabel: 'End consultation',
          onPrimary: _leave,
        );
      case _CallPhase.disconnected:
        return _StatusView(
          icon: LucideIcons.wifiOff,
          title: 'Call disconnected',
          message: 'The connection dropped. You can rejoin the consultation.',
          primaryLabel: 'Rejoin',
          onPrimary: _join,
          secondaryLabel: 'Back to appointments',
          onSecondary: () => context.go('/appointments'),
        );
      case _CallPhase.finalizing:
        return const LoadingView(message: 'Wrapping up your consultation…');
      case _CallPhase.ended:
        if (_finalizeError != null) {
          return _StatusView(
            icon: LucideIcons.alertTriangle,
            title: 'Consultation ended',
            message: 'The call ended, but we could not update the session status: $_finalizeError',
            primaryLabel: 'Retry',
            onPrimary: _finalize,
            secondaryLabel: 'Back to appointments',
            onSecondary: () => context.go('/appointments'),
          );
        }
        return _ConsultationCompletedView(
          appointmentId: widget.appointmentId,
          doctorName: widget.doctorName ?? _completedAppointment?.doctor.name,
          endedByDoctor: _endedByDoctor,
          alreadyReviewed: (_completedAppointment?.reviewed ?? false) ||
              ref.watch(locallyReviewedAppointmentsProvider).contains(widget.appointmentId),
        );
      case _CallPhase.error:
        final error = _error;
        if (error is VideoConfigurationException) {
          return _StatusView(
            icon: LucideIcons.alertCircle,
            title: 'Unable to start the call',
            message: error.message,
            primaryLabel: 'Try again',
            onPrimary: _prepare,
          );
        }
        return ErrorView(
          error: error ?? const ApiException('Unable to start the video consultation.'),
          title: 'Unable to start the call',
          onRetry: _prepare,
        );
    }
  }
}

class _ReadyView extends StatelessWidget {
  final String? doctorName;
  final VoidCallback onJoin;
  const _ReadyView({required this.doctorName, required this.onJoin});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 16),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(gradient: AppColors.brandGradient, shape: BoxShape.circle),
            child: const Icon(LucideIcons.video, color: Colors.white, size: 42),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          doctorName == null ? 'Your room is ready' : 'Ready to meet $doctorName',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        const Text(
          'Find a quiet, well-lit space where you can move freely — your physiotherapist may ask you to demonstrate movements.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: AppColors.bodyText, height: 1.45),
        ),
        const SizedBox(height: 24),
        const InfoCard(
          child: Column(
            children: [
              _Tip(icon: LucideIcons.wifiOff, text: 'Use a stable Wi-Fi or 4G/5G connection'),
              _Tip(icon: LucideIcons.mic, text: 'Camera and microphone access are enabled'),
              _Tip(icon: LucideIcons.shieldCheck, text: 'Private, encrypted session for you and your physio'),
            ],
          ),
        ),
        const SizedBox(height: 24),
        PrimaryActionButton(label: 'Join consultation', icon: LucideIcons.video, onPressed: onJoin),
      ],
    );
  }
}

class _Tip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Tip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.headingText)),
          ),
        ],
      ),
    );
  }
}

class _PermissionView extends StatelessWidget {
  final bool permanentlyDenied;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  const _PermissionView({required this.permanentlyDenied, required this.onRetry, required this.onOpenSettings});

  @override
  Widget build(BuildContext context) {
    return _StatusView(
      icon: LucideIcons.videoOff,
      title: 'Camera & microphone needed',
      message: permanentlyDenied
          ? 'Access is turned off for PhysioPrime. Enable Camera and Microphone in Settings, then come back and try again.'
          : 'Allow camera and microphone access so your physiotherapist can see and hear you.',
      primaryLabel: permanentlyDenied ? 'Open Settings' : 'Allow access',
      onPrimary: permanentlyDenied ? onOpenSettings : onRetry,
      secondaryLabel: permanentlyDenied ? 'I’ve enabled it' : null,
      onSecondary: permanentlyDenied ? onRetry : null,
    );
  }
}

class _StatusView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const _StatusView({
    required this.icon,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(color: AppColors.surfaceSoft, shape: BoxShape.circle),
              child: Icon(icon, color: AppColors.primary, size: 34),
            ),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: AppColors.bodyText, height: 1.45),
            ),
            const SizedBox(height: 24),
            PrimaryActionButton(label: primaryLabel, onPressed: onPrimary),
            if (secondaryLabel != null && onSecondary != null) ...[
              const SizedBox(height: 10),
              SecondaryActionButton(label: secondaryLabel!, onPressed: onSecondary),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConsultationCompletedView extends ConsumerStatefulWidget {
  final String appointmentId;
  final String? doctorName;
  final bool endedByDoctor;
  final bool alreadyReviewed;

  const _ConsultationCompletedView({
    required this.appointmentId,
    this.doctorName,
    required this.endedByDoctor,
    required this.alreadyReviewed,
  });

  @override
  ConsumerState<_ConsultationCompletedView> createState() =>
      _ConsultationCompletedViewState();
}

class _ConsultationCompletedViewState
    extends ConsumerState<_ConsultationCompletedView> {
  static const _minLength = 10;
  static const _labels = ['', 'Poor', 'Fair', 'Good', 'Very good', 'Excellent'];

  int _rating = 0;
  final _commentCtrl = TextEditingController();
  bool _submitting = false;
  late bool _submitted = widget.alreadyReviewed;
  String? _error;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitRating() async {
    if (_submitting || _submitted) return;
    if (_rating < 1 || _rating > 5) {
      setState(() => _error = 'Please select a star rating.');
      return;
    }
    final comment = _commentCtrl.text.trim();
    if (comment.length < _minLength) {
      setState(
        () => _error =
            'Please write at least $_minLength characters about your consultation.',
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(appointmentsRepositoryProvider).submitReview(
            appointmentId: widget.appointmentId,
            rating: _rating,
            comment: comment,
          );
      final notifier =
          ref.read(locallyReviewedAppointmentsProvider.notifier);
      notifier.state = {...notifier.state, widget.appointmentId};
      ref.invalidate(appointmentsProvider);
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitted = true;
      });
      showAppSnack(context, 'Thank you! Your feedback has been submitted.');
    } catch (e) {
      if (!mounted) return;
      final api = ApiException.from(e);
      if (api.isConflict) {
        final notifier =
            ref.read(locallyReviewedAppointmentsProvider.notifier);
        notifier.state = {...notifier.state, widget.appointmentId};
        setState(() {
          _submitting = false;
          _submitted = true;
        });
        return;
      }
      setState(() {
        _submitting = false;
        _error = api.message;
      });
    }
  }

  void _skipForNow() {
    showAppSnack(
      context,
      'You can rate this consultation anytime from My Appointments.',
    );
    context.go('/appointments');
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = widget.endedByDoctor
        ? 'The doctor has ended the consultation and your consultation is completed.'
        : 'Your consultation is completed. Your prescription and notes will appear in your dashboard once shared by your physiotherapist.';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.borderSoft),
            ),
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    gradient: AppColors.brandGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.checkCircle2,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Consultation Completed',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.bodyText,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_submitted)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.borderSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(LucideIcons.star, color: Color(0xFFF59E0B), size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Thank you for rating your consultation!',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.headingText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  PrimaryActionButton(
                    label: 'Back to appointments',
                    onPressed: () => context.go('/appointments'),
                  ),
                  const SizedBox(height: 10),
                  SecondaryActionButton(
                    label: 'Go to history',
                    onPressed: () => context.go('/history'),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.borderSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.doctorName != null
                        ? 'Rate your session with ${widget.doctorName}'
                        : 'Rate your consultation',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.headingText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Your feedback helps us maintain top clinical quality.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 1; i <= 5; i++)
                        IconButton(
                          tooltip: '$i star${i == 1 ? '' : 's'}',
                          iconSize: 36,
                          onPressed: _submitting
                              ? null
                              : () => setState(() {
                                    _rating = i;
                                    _error = null;
                                  }),
                          icon: Icon(
                            i <= _rating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: i <= _rating
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFFCBD5E1),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(
                    height: 20,
                    child: Text(
                      _labels[_rating],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.headingText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _commentCtrl,
                    enabled: !_submitting,
                    maxLines: 3,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    decoration: InputDecoration(
                      hintText: 'How was your session? What helped most?',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.borderSoft),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  PrimaryActionButton(
                    label: _submitting ? 'Submitting…' : 'Submit rating',
                    icon: LucideIcons.send,
                    loading: _submitting,
                    onPressed: _rating == 0 ? null : _submitRating,
                  ),
                  const SizedBox(height: 10),
                  SecondaryActionButton(
                    label: 'Skip for now',
                    onPressed: _submitting ? null : _skipForNow,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
