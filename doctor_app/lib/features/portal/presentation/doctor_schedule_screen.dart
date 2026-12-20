import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../data/doctor_repository.dart';
import '../domain/doctor_models.dart';
import '../providers/doctor_portal_providers.dart';

class DoctorScheduleScreen extends ConsumerStatefulWidget {
  const DoctorScheduleScreen({super.key});

  @override
  ConsumerState<DoctorScheduleScreen> createState() =>
      _DoctorScheduleScreenState();
}

class _DoctorScheduleScreenState extends ConsumerState<DoctorScheduleScreen> {
  static const List<String> _dayNames = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  List<DoctorScheduleWindow>? _editingWindows;
  bool _saving = false;

  void _initFromLoaded(List<DoctorScheduleWindow> loaded) {
    if (_editingWindows != null) return;
    if (loaded.isNotEmpty) {
      _editingWindows = List.of(loaded);
    } else {
      // Default Mon-Sat 09:00-13:00 and 16:00-20:00
      _editingWindows = [
        for (var d = 1; d <= 6; d++)
          DoctorScheduleWindow(
            dayOfWeek: d,
            windowStart: '09:00',
            windowEnd: '13:00',
            maxPatients: 1,
            active: true,
          ),
      ];
    }
  }

  Future<void> _saveSchedules() async {
    final windows = _editingWindows;
    if (windows == null || _saving) return;

    setState(() => _saving = true);
    try {
      final saved =
          await ref.read(doctorRepositoryProvider).saveSchedules(windows);
      setState(() => _editingWindows = List.of(saved));
      ref.invalidate(doctorSchedulesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Weekly schedule saved successfully!'),
            backgroundColor: Color(0xFF0D9488),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ApiException.from(e).message),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _addWindow(int dayOfWeek) {
    setState(() {
      _editingWindows = [
        ...?_editingWindows,
        DoctorScheduleWindow(
          dayOfWeek: dayOfWeek,
          windowStart: '09:00',
          windowEnd: '12:00',
          maxPatients: 1,
          active: true,
        ),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final schedulesAsync = ref.watch(doctorSchedulesProvider);
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: FrostedGlassAppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Weekly Schedule'),
        actions: [
          TextButton.icon(
            onPressed: _saving ? null : _saveSchedules,
            icon: _saving
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LucideIcons.check, size: 16),
            label: const Text(
              'Save',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      body: schedulesAsync.when(
        data: (loaded) {
          _initFromLoaded(loaded);
          final windows = _editingWindows ?? [];

          return ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20, topPadding + 12, 20, 40),
            itemCount: 7,
            itemBuilder: (context, dayIndex) {
              final dayWindows = windows
                  .asMap()
                  .entries
                  .where((e) => e.value.dayOfWeek == dayIndex)
                  .toList();

              final activeCount =
                  dayWindows.where((e) => e.value.active).length;
              final summary = dayWindows.isEmpty
                  ? 'Day Off'
                  : '$activeCount active window${activeCount == 1 ? '' : 's'}';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Theme(
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    title: Text(
                      _dayNames[dayIndex],
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    subtitle: Text(
                      summary,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: dayWindows.isEmpty
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF0891B2),
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton.icon(
                          onPressed: () => _addWindow(dayIndex),
                          icon: const Icon(LucideIcons.plus, size: 14),
                          label: const Text('Add'),
                        ),
                        const Icon(
                          LucideIcons.chevronDown,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                      ],
                    ),
                    children: [
                      if (dayWindows.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Text(
                            'No consultation windows configured for this day.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        )
                      else
                        for (final entry in dayWindows)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              children: [
                                Switch(
                                  value: entry.value.active,
                                  activeThumbColor: const Color(0xFF0891B2),
                                  onChanged: (v) {
                                    setState(() {
                                      _editingWindows![entry.key] =
                                          entry.value.copyWith(active: v);
                                    });
                                  },
                                ),
                                Expanded(
                                  child: Text(
                                    '${entry.value.windowStart} – ${entry.value.windowEnd} (Max ${entry.value.maxPatients})',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                ),
                                PopupMenuButton<int>(
                                  tooltip: 'Max Patients per Window',
                                  initialValue: entry.value.maxPatients,
                                  onSelected: (cap) {
                                    setState(() {
                                      _editingWindows![entry.key] = entry.value
                                          .copyWith(maxPatients: cap);
                                    });
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 1,
                                      child: Text('Max 1 Patient'),
                                    ),
                                    PopupMenuItem(
                                      value: 2,
                                      child: Text('Max 2 Patients'),
                                    ),
                                    PopupMenuItem(
                                      value: 3,
                                      child: Text('Max 3 Patients'),
                                    ),
                                  ],
                                  child: const Padding(
                                    padding: EdgeInsets.all(6),
                                    child: Icon(
                                      LucideIcons.users,
                                      size: 16,
                                      color: Color(0xFF0891B2),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    LucideIcons.trash2,
                                    size: 16,
                                    color: Color(0xFFEF4444),
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _editingWindows!.removeAt(entry.key);
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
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
    );
  }
}
