import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../../../core/widgets/skeleton_card.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../domain/doctor_models.dart';
import '../providers/doctor_portal_providers.dart';

class DoctorAppointmentsScreen extends ConsumerWidget {
  const DoctorAppointmentsScreen({super.key});

  static const List<(String, String)> _tabs = [
    ('upcoming', 'Upcoming'),
    ('completed', 'Completed'),
    ('cancelled', 'Cancelled'),
    ('no_show', 'No-Show'),
    ('all', 'All'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(doctorAppointmentsFilterProvider);
    final apptsAsync = ref.watch(doctorAppointmentsProvider);
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: FrostedGlassAppBar(
        title: const Text('Appointments'),
        actions: [
          if (filter.date != null)
            TextButton.icon(
              onPressed: () => ref
                  .read(doctorAppointmentsFilterProvider.notifier)
                  .update((s) => s.copyWith(clearDate: true)),
              icon: const Icon(LucideIcons.x, size: 14),
              label: Text(
                filter.date!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          IconButton(
            tooltip: 'Filter by Date',
            icon: const Icon(LucideIcons.calendar, size: 20),
            onPressed: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate:
                    DateTime.tryParse(filter.date ?? '') ?? now,
                firstDate: DateTime(now.year - 1),
                lastDate: DateTime(now.year + 1),
              );
              if (picked != null) {
                final dateStr =
                    '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                ref
                    .read(doctorAppointmentsFilterProvider.notifier)
                    .update((s) => s.copyWith(date: dateStr));
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(height: topPadding + 6),
          // Status filter chips
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _tabs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final (key, label) = _tabs[index];
                final selected = filter.status == key;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: const Color(0xFF0891B2),
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: selected
                        ? const Color(0xFF0891B2)
                        : const Color(0xFFE2E8F0),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : const Color(0xFF475569),
                  ),
                  onSelected: (_) {
                    ref
                        .read(doctorAppointmentsFilterProvider.notifier)
                        .update((s) => s.copyWith(status: key));
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFF0891B2),
              onRefresh: () async {
                ref.invalidate(doctorAppointmentsProvider);
                await ref.read(doctorAppointmentsProvider.future);
              },
              child: apptsAsync.when(
                data: (appts) {
                  if (appts.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(32),
                      children: [
                        const SizedBox(height: 48),
                        Container(
                          width: 68,
                          height: 68,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE0F2FE),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            LucideIcons.calendarX2,
                            size: 30,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No matching appointments',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Switch status filters above or pull down to refresh your clinical queue.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    );
                  }
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 120),
                    itemCount: appts.length,
                    itemBuilder: (context, index) {
                      final apt = appts[index];
                      return StaggeredEntrance(
                        index: index,
                        child: _DoctorAppointmentCard(
                          appointment: apt,
                          onTap: () => context.push(
                            '/appointment/${Uri.encodeComponent(apt.bookingId)}',
                            extra: apt,
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                  children: const [
                    SkeletonCard(height: 120, borderRadius: 20),
                    SizedBox(height: 12),
                    SkeletonCard(height: 120, borderRadius: 20),
                    SizedBox(height: 12),
                    SkeletonCard(height: 120, borderRadius: 20),
                  ],
                ),
                error: (e, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.alertCircle,
                          color: Color(0xFFEF4444),
                          size: 36,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          e.toString(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: () =>
                              ref.invalidate(doctorAppointmentsProvider),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoctorAppointmentCard extends StatelessWidget {
  final DoctorAppointmentModel appointment;
  final VoidCallback onTap;

  const _DoctorAppointmentCard({
    required this.appointment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isOnline = appointment.isOnline;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: isOnline
                          ? const Color(0xFFCCFBF1)
                          : const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      isOnline ? LucideIcons.video : LucideIcons.home,
                      color: isOnline
                          ? const Color(0xFF0D9488)
                          : const Color(0xFF0284C7),
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                appointment.patientName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              Money.fromPaise(appointment.feePaise),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0891B2),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${appointment.bookingId} · ${isOnline ? 'Online Video' : 'Home Visit'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (appointment.symptom != null &&
                  appointment.symptom!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Concern: ${appointment.symptom}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF334155),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.calendar,
                        size: 13.5,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${appointment.date} · ${appointment.timeSlot}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      _StatusChip(
                        label: appointment.isPaid
                            ? 'Paid'
                            : (appointment.isPostpay ? 'Post-Pay' : 'Pending'),
                        bgColor: appointment.isPaid
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEF3C7),
                        textColor: appointment.isPaid
                            ? const Color(0xFF15803D)
                            : const Color(0xFFD97706),
                      ),
                      const SizedBox(width: 6),
                      _StatusChip(
                        label: appointment.isSessionStarted &&
                                appointment.isUpcoming
                            ? 'In Session'
                            : appointment.status.toUpperCase(),
                        bgColor: appointment.isCompleted
                            ? const Color(0xFFCCFBF1)
                            : (appointment.isUpcoming
                                ? const Color(0xFFE0F2FE)
                                : const Color(0xFFFEE2E2)),
                        textColor: appointment.isCompleted
                            ? const Color(0xFF0F766E)
                            : (appointment.isUpcoming
                                ? const Color(0xFF0369A1)
                                : const Color(0xFFB91C1C)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _StatusChip({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ),
    );
  }
}
