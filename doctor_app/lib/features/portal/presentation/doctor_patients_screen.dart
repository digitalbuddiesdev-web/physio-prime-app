import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../../../core/widgets/skeleton_card.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../domain/doctor_models.dart';
import '../providers/doctor_portal_providers.dart';

class DoctorPatientsScreen extends ConsumerStatefulWidget {
  const DoctorPatientsScreen({super.key});

  @override
  ConsumerState<DoctorPatientsScreen> createState() =>
      _DoctorPatientsScreenState();
}

class _DoctorPatientsScreenState extends ConsumerState<DoctorPatientsScreen> {
  String _searchQuery = '';

  void _showPatientDetailSheet(BuildContext context, int patientId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => _PatientEhrSheet(patientId: patientId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final patientsAsync = ref.watch(doctorPatientsProvider);
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: const FrostedGlassAppBar(
        title: Text('My Patients & EHR'),
      ),
      body: Column(
        children: [
          SizedBox(height: topPadding + 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
              decoration: InputDecoration(
                hintText: 'Search patient by name, phone, or email...',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF94A3B8),
                ),
                prefixIcon: const Icon(
                  LucideIcons.search,
                  size: 18,
                  color: Color(0xFF0891B2),
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFF0891B2),
              onRefresh: () async {
                ref.invalidate(doctorPatientsProvider);
                await ref.read(doctorPatientsProvider.future);
              },
              child: patientsAsync.when(
                data: (patients) {
                  final filtered = _searchQuery.isEmpty
                      ? patients
                      : patients.where((p) {
                          final q = _searchQuery.toLowerCase();
                          return p.name.toLowerCase().contains(q) ||
                              p.email.toLowerCase().contains(q) ||
                              (p.phone?.toLowerCase().contains(q) ?? false);
                        }).toList();

                  if (filtered.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(32),
                      children: const [
                        SizedBox(height: 48),
                        Icon(
                          LucideIcons.users,
                          size: 42,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(height: 14),
                        Text(
                          'No Treated Patients Found',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Patients appear here automatically once their first consultation with you is completed.',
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
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final patient = filtered[index];
                      return StaggeredEntrance(
                        index: index,
                        child: _PatientTile(
                          patient: patient,
                          onTap: () =>
                              _showPatientDetailSheet(context, patient.id),
                        ),
                      );
                    },
                  );
                },
                loading: () => ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                  children: const [
                    SkeletonCard(height: 88, borderRadius: 18),
                    SizedBox(height: 12),
                    SkeletonCard(height: 88, borderRadius: 18),
                  ],
                ),
                error: (e, _) => Center(
                  child: ElevatedButton(
                    onPressed: () => ref.invalidate(doctorPatientsProvider),
                    child: const Text('Retry'),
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

class _PatientTile extends StatelessWidget {
  final DoctorPatientModel patient;
  final VoidCallback onTap;

  const _PatientTile({required this.patient, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final initial = patient.name.isNotEmpty
        ? patient.name[0].toUpperCase()
        : 'P';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: const Color(0xFFE0F2FE),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0284C7),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patient.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (patient.gender != null) patient.gender!,
                        if (patient.age != null) '${patient.age} yrs',
                        if (patient.phone != null) patient.phone!,
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCCFBF1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${patient.visitCount} ${patient.visitCount == 1 ? 'visit' : 'visits'}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  ),
                  if (patient.lastVisit != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Last: ${patient.lastVisit}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PatientEhrSheet extends ConsumerWidget {
  final int patientId;
  const _PatientEhrSheet({required this.patientId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(doctorPatientDetailProvider(patientId));

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      maxChildSize: 0.94,
      minChildSize: 0.5,
      builder: (context, scrollCtrl) {
        return detailAsync.when(
          data: (detail) {
            final p = detail.patient;
            return ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: const Color(0xFF0891B2),
                      child: Text(
                        p.name.isNotEmpty ? p.name[0].toUpperCase() : 'P',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            p.email,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (p.phone != null && p.phone!.isNotEmpty)
                      IconButton(
                        icon: const Icon(
                          LucideIcons.phoneCall,
                          color: Color(0xFF0891B2),
                        ),
                        onPressed: () =>
                            launchUrl(Uri.parse('tel:${p.phone}')),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (p.age != null) _VitalBadge(label: 'Age: ${p.age} yrs'),
                    if (p.gender != null)
                      _VitalBadge(label: 'Gender: ${p.gender}'),
                    if (p.weight != null)
                      _VitalBadge(label: 'Weight: ${p.weight} kg'),
                    if (p.height != null)
                      _VitalBadge(label: 'Height: ${p.height} cm'),
                  ],
                ),
                const Divider(height: 28),
                const Text(
                  'Issued Prescriptions & Rehab Plans',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                if (detail.prescriptions.isEmpty)
                  const Text(
                    'No prescriptions recorded for this patient yet.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  )
                else
                  for (final presc in detail.prescriptions)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            presc.diagnosis ?? 'Clinical Prescription',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          if (presc.date != null)
                            Text(
                              'Session Date: ${presc.date}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          const SizedBox(height: 6),
                          for (final m in presc.medicines)
                            Text(
                              '• ${m.name} (${[m.dosage, m.frequency, m.duration].where((s) => s.isNotEmpty).join(' · ')})',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          if (presc.advice != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Advice: ${presc.advice}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                const SizedBox(height: 16),
                const Text(
                  'Appointment History',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                for (final apt in detail.appointments)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${apt.date} · ${apt.timeSlot}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${apt.bookingId} · ${apt.mode.toUpperCase()} · ${apt.status.toUpperCase()}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          Money.fromPaise(apt.feePaise),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0891B2),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: Color(0xFF0891B2)),
          ),
          error: (e, _) => Center(child: Text(e.toString())),
        );
      },
    );
  }
}

class _VitalBadge extends StatelessWidget {
  final String label;
  const _VitalBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF334155),
        ),
      ),
    );
  }
}
