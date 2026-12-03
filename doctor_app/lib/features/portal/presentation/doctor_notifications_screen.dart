import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/utils/ist_time.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../domain/doctor_models.dart';
import '../providers/doctor_portal_providers.dart';

enum _DoctorNotifFilter { all, unread }

class DoctorNotificationsScreen extends ConsumerStatefulWidget {
  const DoctorNotificationsScreen({super.key});

  @override
  ConsumerState<DoctorNotificationsScreen> createState() =>
      _DoctorNotificationsScreenState();
}

class _DoctorNotificationsScreenState
    extends ConsumerState<DoctorNotificationsScreen> {
  _DoctorNotifFilter _filter = _DoctorNotifFilter.all;

  @override
  Widget build(BuildContext context) {
    final notifsAsync = ref.watch(doctorNotificationsProvider);
    final unreadCount = ref.watch(doctorUnreadNotificationsCountProvider);
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: FrostedGlassAppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Notification Center'),
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: () =>
                  ref.read(doctorNotificationsProvider.notifier).markAllRead(),
              child: const Text(
                'Mark all read',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0891B2),
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: const Color(0xFF0891B2),
        onRefresh: () =>
            ref.read(doctorNotificationsProvider.notifier).load(),
        child: notifsAsync.when(
          data: (items) {
            final filtered = _filter == _DoctorNotifFilter.unread
                ? items.where((n) => !n.read).toList(growable: false)
                : items;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(20, topPadding + 12, 20, 40),
              children: [
                _DoctorFilterBar(
                  filter: _filter,
                  totalCount: items.length,
                  unreadCount: unreadCount,
                  onChanged: (f) => setState(() => _filter = f),
                ),
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: Column(
                      children: [
                        const Icon(
                          LucideIcons.bell,
                          size: 42,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _filter == _DoctorNotifFilter.unread
                              ? 'No unread notifications'
                              : "You're all caught up",
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _filter == _DoctorNotifFilter.unread
                              ? 'Switch to All to review past patient bookings, reschedules, and payout updates.'
                              : 'Patient booking confirmations, reschedule requests, and payout alerts will appear here.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final n in filtered) _DoctorNotifTile(notification: n),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: Color(0xFF0891B2)),
          ),
          error: (e, _) => Center(child: Text(e.toString())),
        ),
      ),
    );
  }
}

class _DoctorFilterBar extends StatelessWidget {
  final _DoctorNotifFilter filter;
  final int totalCount;
  final int unreadCount;
  final ValueChanged<_DoctorNotifFilter> onChanged;

  const _DoctorFilterBar({
    required this.filter,
    required this.totalCount,
    required this.unreadCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _DoctorFilterChip(
              label: 'All ($totalCount)',
              selected: filter == _DoctorNotifFilter.all,
              onTap: () => onChanged(_DoctorNotifFilter.all),
            ),
          ),
          Expanded(
            child: _DoctorFilterChip(
              label: 'Unread ($unreadCount)',
              selected: filter == _DoctorNotifFilter.unread,
              onTap: () => onChanged(_DoctorNotifFilter.unread),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoctorFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DoctorFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0891B2) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}

class _DoctorNotifTile extends ConsumerWidget {
  final DoctorNotificationModel notification;

  const _DoctorNotifTile({required this.notification});

  static ({IconData icon, String label, Color color}) _meta(
    DoctorNotificationModel n,
  ) {
    final t = n.type.toLowerCase();
    final text = '${n.title} ${n.body ?? ''}'.toLowerCase();
    if (t.contains('payout') ||
        t.contains('earning') ||
        text.contains('payout') ||
        text.contains('settlement')) {
      return (
        icon: LucideIcons.wallet,
        label: 'Payout',
        color: const Color(0xFF0D9488),
      );
    }
    if (t.contains('video') || text.contains('video')) {
      return (
        icon: LucideIcons.video,
        label: 'Video Call',
        color: const Color(0xFF0284C7),
      );
    }
    if (t.contains('booking') ||
        t.contains('appointment') ||
        text.contains('booking') ||
        text.contains('appointment') ||
        text.contains('patient')) {
      return (
        icon: LucideIcons.calendarCheck,
        label: 'Appointment',
        color: const Color(0xFF0891B2),
      );
    }
    return (
      icon: LucideIcons.bellRing,
      label: 'Clinical Update',
      color: const Color(0xFF0284C7),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = notification;
    final meta = _meta(n);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: n.read ? Colors.white : const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: n.read ? const Color(0xFFF1F5F9) : const Color(0xFFBAE6FD),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          if (!n.read) {
            ref.read(doctorNotificationsProvider.notifier).markRead(n.id);
          }
          _showDoctorNotificationDetail(context, n, meta);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: meta.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(meta.icon, size: 18, color: meta.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: meta.color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            meta.label,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: meta.color,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (n.createdAt != null)
                          Text(
                            IstTime.dateTime(n.createdAt!),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      n.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: n.read ? FontWeight.w700 : FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    if (n.body != null && n.body!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        n.body!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF475569),
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      'Tap to view details',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: meta.color,
                      ),
                    ),
                  ],
                ),
              ),
              if (!n.read)
                Container(
                  margin: const EdgeInsets.only(left: 8, top: 4),
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0891B2),
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showDoctorNotificationDetail(
  BuildContext context,
  DoctorNotificationModel n,
  ({IconData icon, String label, Color color}) meta,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        24 + MediaQuery.paddingOf(sheetCtx).bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: meta.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(meta.icon, size: 20, color: meta.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meta.label.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: meta.color,
                      ),
                    ),
                    if (n.createdAt != null)
                      Text(
                        IstTime.dateTime(n.createdAt!),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            n.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
              height: 1.3,
            ),
          ),
          if (n.body != null && n.body!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                n.body!,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF334155),
                  height: 1.5,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (meta.label == 'Appointment' || meta.label == 'Video Call') ...[
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0891B2),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                Navigator.pop(sheetCtx);
                context.go('/appointments');
              },
              icon: const Icon(LucideIcons.calendarCheck, size: 18),
              label: const Text(
                'Open Appointments',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 10),
          ] else if (meta.label == 'Payout') ...[
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0891B2),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                Navigator.pop(sheetCtx);
                context.go('/finance');
              },
              icon: const Icon(LucideIcons.wallet, size: 18),
              label: const Text(
                'View Finance & Payouts',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 10),
          ],
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF475569),
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => Navigator.pop(sheetCtx),
            child: const Text(
              'Close',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}
