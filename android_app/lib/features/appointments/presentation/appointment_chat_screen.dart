import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/utils/ist_time.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/appointment_chat_repository.dart';
import '../domain/appointment_model.dart';

/// Appointment-scoped chat between the patient and the assigned physiotherapist.
class AppointmentChatScreen extends ConsumerStatefulWidget {
  final String appointmentId;
  final AppointmentModel? appointment;
  final String? doctorName;

  const AppointmentChatScreen({
    super.key,
    required this.appointmentId,
    this.appointment,
    this.doctorName,
  });

  @override
  ConsumerState<AppointmentChatScreen> createState() =>
      _AppointmentChatScreenState();
}

class _AppointmentChatScreenState extends ConsumerState<AppointmentChatScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  List<AppointmentChatMessage> _messages = const [];
  bool _loading = true;
  bool _sending = false;
  String? _error;
  Timer? _pollTimer;

  bool get _isCancelled => widget.appointment?.isCancelled ?? false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _loadMessages(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final list = await ref
          .read(appointmentChatRepositoryProvider)
          .fetchMessages(widget.appointmentId);
      if (!mounted) return;
      final hadMore = list.length != _messages.length;
      setState(() {
        _messages = list;
        _loading = false;
        _error = null;
      });
      if (hadMore) _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _error = ApiException.from(e).message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _send() async {
    if (_sending || _isCancelled) return;
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;

    final user = ref.read(authStateProvider).user;
    final senderName = (user?.fullName?.trim().isNotEmpty ?? false)
        ? user!.fullName!.trim()
        : 'Patient';

    setState(() => _sending = true);
    try {
      final sent = await ref
          .read(appointmentChatRepositoryProvider)
          .sendMessage(
            appointmentId: widget.appointmentId,
            text: text,
            senderName: senderName,
          );
      if (!mounted) return;
      _msgCtrl.clear();
      setState(() {
        _messages = [..._messages, sent];
        _sending = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showAppSnack(context, ApiException.from(e).message, error: true);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final docName =
        widget.doctorName ?? widget.appointment?.doctor.name ?? 'Physiotherapist';
    final whenLabel = widget.appointment?.whenLabel;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: FrostedGlassAppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/appointments'),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              docName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              whenLabel != null
                  ? 'Appointment Chat • $whenLabel'
                  : 'Appointment Chat',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const LoadingView(message: 'Loading appointment messages…')
                : _error != null
                    ? ErrorView(
                        error: ApiException(_error!),
                        onRetry: () => _loadMessages(),
                      )
                    : _messages.isEmpty
                        ? EmptyStateView(
                            icon: LucideIcons.messageSquare,
                            title: 'No messages yet',
                            message:
                                'Send a message to $docName regarding this appointment.',
                          )
                        : ListView.builder(
                            controller: _scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                            itemCount: _messages.length,
                            itemBuilder: (_, i) =>
                                _ChatBubble(message: _messages[i]),
                          ),
          ),
          _buildInputBar(context),
        ],
      ),
    );
  }

  Widget _buildInputBar(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    if (_isCancelled) {
      return Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottom),
        color: const Color(0xFFFEF2F2),
        child: const Row(
          children: [
            Icon(LucideIcons.info, size: 16, color: AppColors.error),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'This appointment was cancelled. Chat is only available for active or completed appointments.',
                style: TextStyle(fontSize: 12.5, color: AppColors.error),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.borderSoft)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _msgCtrl,
              enabled: !_sending,
              textCapitalization: TextCapitalization.sentences,
              minLines: 1,
              maxLines: 4,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: 'Message about this appointment…',
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: AppColors.borderSoft),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: AppColors.borderSoft),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(LucideIcons.send, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final AppointmentChatMessage message;

  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isMine = message.isPatient;
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.76,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: isMine ? AppColors.primaryGradient : null,
          color: isMine ? null : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMine ? 18 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 18),
          ),
          border: isMine ? null : Border.all(color: AppColors.borderSoft),
        ),
        child: Column(
          crossAxisAlignment:
              isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isMine) ...[
              Text(
                message.senderName,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 2),
            ],
            Text(
              message.text,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: isMine ? Colors.white : AppColors.headingText,
              ),
            ),
            if (message.createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                IstTime.dateTime(message.createdAt!),
                style: TextStyle(
                  fontSize: 10,
                  color: isMine
                      ? Colors.white.withValues(alpha: 0.8)
                      : const Color(0xFF94A3B8),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
