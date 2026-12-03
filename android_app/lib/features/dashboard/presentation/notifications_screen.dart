import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/ist_time.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/notification_model.dart';
import '../providers/dashboard_provider.dart';

enum _NotifFilter { all, unread }

/// Complete Notification Center with All/Unread filters, categorized cards,
/// and a detailed view sheet on tap.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  _NotifFilter _filter = _NotifFilter.all;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationsCountProvider);
    final controller = ref.read(notificationsProvider.notifier);
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: FrostedGlassAppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/history'),
        ),
        title: const Text('Notification Center'),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () async {
                final error = await controller.markAllRead();
                if (error != null && context.mounted) {
                  showAppSnack(context, error, error: true);
                }
              },
              child: const Text(
                'Mark all read',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        edgeOffset: topPadding,
        onRefresh: controller.load,
        child: async.when(
          skipLoadingOnRefresh: true,
          loading: () => ListView(
            padding: EdgeInsets.only(top: topPadding),
            children: const [LoadingView(message: 'Loading notifications…')],
          ),
          error: (e, _) => ListView(
            padding: EdgeInsets.only(top: topPadding),
            children: [ErrorView(error: e, onRetry: controller.load)],
          ),
          data: (items) {
            final filtered = _filter == _NotifFilter.unread
                ? items.where((n) => !n.read).toList(growable: false)
                : items;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(16, topPadding + 12, 16, 40),
              children: [
                _FilterBar(
                  filter: _filter,
                  totalCount: items.length,
                  unreadCount: unread,
                  onChanged: (f) => setState(() => _filter = f),
                ),
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 32),
                    child: EmptyStateView(
                      icon: LucideIcons.bellOff,
                      title: _filter == _NotifFilter.unread
                          ? 'No unread notifications'
                          : 'You’re all caught up',
                      message: _filter == _NotifFilter.unread
                          ? 'Switch to All to review your past booking updates, reminders, and prescription alerts.'
                          : 'Booking updates, reminders and prescription alerts will appear here.',
                    ),
                  )
                else
                  for (var i = 0; i < filtered.length; i++) ...[
                    NotificationTile(notification: filtered[i]),
                    if (i < filtered.length - 1) const SizedBox(height: 10),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final _NotifFilter filter;
  final int totalCount;
  final int unreadCount;
  final ValueChanged<_NotifFilter> onChanged;

  const _FilterBar({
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
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Row(
        children: [
          Expanded(
            child: _FilterChip(
              label: 'All ($totalCount)',
              selected: filter == _NotifFilter.all,
              onTap: () => onChanged(_NotifFilter.all),
            ),
          ),
          Expanded(
            child: _FilterChip(
              label: 'Unread ($unreadCount)',
              selected: filter == _NotifFilter.unread,
              onTap: () => onChanged(_NotifFilter.unread),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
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
          gradient: selected ? AppColors.primaryGradient : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.bodyText,
          ),
        ),
      ),
    );
  }
}

/// A single notification row; tapping opens the full detail sheet and marks
/// unread notifications as read.
class NotificationTile extends ConsumerWidget {
  final NotificationModel notification;
  const NotificationTile({super.key, required this.notification});

  static ({IconData icon, String label, Color color}) _meta(
    NotificationModel n,
  ) {
    final t = (n.type ?? '').toLowerCase();
    final text = '${n.title} ${n.body ?? ''}'.toLowerCase();
    if (t.contains('prescription') || text.contains('prescription')) {
      return (
        icon: LucideIcons.pill,
        label: 'Prescription',
        color: const Color(0xFF0D9488),
      );
    }
    if (t.contains('video') ||
        text.contains('video') ||
        text.contains('consultation call')) {
      return (
        icon: LucideIcons.video,
        label: 'Video Call',
        color: const Color(0xFF0284C7),
      );
    }
    if (t.contains('payment') ||
        text.contains('payment') ||
        text.contains('refund')) {
      return (
        icon: LucideIcons.wallet,
        label: 'Payment',
        color: const Color(0xFF7C3AED),
      );
    }
    if (t.contains('appointment') ||
        t.contains('booking') ||
        text.contains('appointment') ||
        text.contains('booking') ||
        text.contains('session')) {
      return (
        icon: LucideIcons.calendarCheck,
        label: 'Appointment',
        color: AppColors.primary,
      );
    }
    return (
      icon: LucideIcons.bell,
      label: 'Update',
      color: AppColors.primary,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = notification;
    final meta = _meta(n);

    Future<void> openDetail() async {
      if (!n.read) {
        final error =
            await ref.read(notificationsProvider.notifier).markRead(n.id);
        if (error != null && context.mounted) {
          showAppSnack(context, error, error: true);
        }
      }
      if (!context.mounted) return;
      await _showNotificationDetailSheet(context, n, meta);
    }

    return Semantics(
      label: '${n.read ? '' : 'Unread. '}${n.title}',
      button: true,
      child: Material(
        color: n.read ? Colors.white : AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: openDetail,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: n.read
                    ? AppColors.borderSoft
                    : AppColors.primary.withValues(alpha: 0.25),
              ),
            ),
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
                          fontWeight:
                              n.read ? FontWeight.w600 : FontWeight.w800,
                          color: AppColors.headingText,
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
                            color: AppColors.bodyText,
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
                  Padding(
                    padding: const EdgeInsets.only(left: 8, top: 4),
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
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

Future<void> _showNotificationDetailSheet(
  BuildContext context,
  NotificationModel n,
  ({IconData icon, String label, Color color}) meta,
) {
  final isPrescription = meta.label == 'Prescription';
  final isAppointment =
      meta.label == 'Appointment' || meta.label == 'Video Call';

  return showModalBottomSheet<void>(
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
              color: AppColors.headingText,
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
                border: Border.all(color: AppColors.borderSoft),
              ),
              child: Text(
                n.body!,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.bodyText,
                  height: 1.5,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (isPrescription) ...[
            PrimaryActionButton(
              label: 'View prescriptions',
              icon: LucideIcons.pill,
              onPressed: () {
                Navigator.pop(sheetCtx);
                context.push('/prescriptions');
              },
            ),
            const SizedBox(height: 10),
          ] else if (isAppointment) ...[
            PrimaryActionButton(
              label: 'View appointments',
              icon: LucideIcons.calendarCheck,
              onPressed: () {
                Navigator.pop(sheetCtx);
                context.go('/appointments');
              },
            ),
            const SizedBox(height: 10),
          ],
          SecondaryActionButton(
            label: 'Close',
            onPressed: () => Navigator.pop(sheetCtx),
          ),
        ],
      ),
    ),
  );
}
