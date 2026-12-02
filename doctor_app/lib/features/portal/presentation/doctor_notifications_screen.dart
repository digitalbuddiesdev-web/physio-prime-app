import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../providers/doctor_portal_providers.dart';

class DoctorNotificationsScreen extends ConsumerWidget {
  const DoctorNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        title: const Text('Clinical Notifications'),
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
            if (items.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(24, topPadding + 60, 24, 40),
                children: const [
                  Icon(LucideIcons.bell, size: 42, color: Color(0xFF94A3B8)),
                  SizedBox(height: 14),
                  Text(
                    "You're all caught up",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Patient booking confirmations, reschedule requests, and payout alerts will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                ],
              );
            }

            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(20, topPadding + 12, 20, 40),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final n = items[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: n.read ? Colors.white : const Color(0xFFF0F9FF),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: n.read
                          ? const Color(0xFFF1F5F9)
                          : const Color(0xFFBAE6FD),
                    ),
                  ),
                  child: ListTile(
                    onTap: () => ref
                        .read(doctorNotificationsProvider.notifier)
                        .markRead(n.id),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: n.read
                            ? const Color(0xFFF1F5F9)
                            : const Color(0xFFE0F2FE),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.bellRing,
                        size: 18,
                        color: n.read
                            ? const Color(0xFF64748B)
                            : const Color(0xFF0284C7),
                      ),
                    ),
                    title: Text(
                      n.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            n.read ? FontWeight.w700 : FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    subtitle: n.body != null
                        ? Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              n.body!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF475569),
                              ),
                            ),
                          )
                        : null,
                  ),
                );
              },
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
