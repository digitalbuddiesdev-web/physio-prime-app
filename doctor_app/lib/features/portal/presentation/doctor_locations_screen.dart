import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../data/doctor_repository.dart';
import '../providers/doctor_portal_providers.dart';

class DoctorLocationsScreen extends ConsumerStatefulWidget {
  const DoctorLocationsScreen({super.key});

  @override
  ConsumerState<DoctorLocationsScreen> createState() =>
      _DoctorLocationsScreenState();
}

class _DoctorLocationsScreenState extends ConsumerState<DoctorLocationsScreen> {
  bool _busy = false;

  void _showSnack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            error ? const Color(0xFFDC2626) : const Color(0xFF0D9488),
      ),
    );
  }

  Future<void> _showAddLocationSheet() async {
    final nameCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final cityCtrl = TextEditingController(text: 'Nagpur');
    final addressCtrl = TextEditingController();
    final pincodeCtrl = TextEditingController();
    final radiusCtrl = TextEditingController(text: '10');
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                28 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Add Service Location',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Location / Clinic Name *',
                        hintText: 'e.g. Dharampeth Rehab Center',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: areaCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Area / Locality',
                              hintText: 'e.g. Dharampeth',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: cityCtrl,
                            decoration: const InputDecoration(
                              labelText: 'City',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: addressCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Full Street Address',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: pincodeCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Pincode',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: radiusCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Service Radius (km)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0891B2),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: saving
                          ? null
                          : () async {
                              if (nameCtrl.text.trim().isEmpty) return;
                              setSheetState(() => saving = true);
                              try {
                                await ref
                                    .read(doctorRepositoryProvider)
                                    .createLocation(
                                      name: nameCtrl.text,
                                      area: areaCtrl.text,
                                      city: cityCtrl.text,
                                      address: addressCtrl.text,
                                      pincode: pincodeCtrl.text,
                                      radiusKm: radiusCtrl.text,
                                    );
                                ref.invalidate(doctorLocationsProvider);
                                if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                                _showSnack('Service location added!');
                              } catch (e) {
                                setSheetState(() => saving = false);
                                _showSnack(
                                  ApiException.from(e).message,
                                  error: true,
                                );
                              }
                            },
                      child: const Text('Add Location'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationsAsync = ref.watch(doctorLocationsProvider);
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: FrostedGlassAppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Service Locations'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.plus),
            tooltip: 'Add Location',
            onPressed: _showAddLocationSheet,
          ),
        ],
      ),
      body: locationsAsync.when(
        data: (payload) {
          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20, topPadding + 12, 20, 40),
            children: [
              // Home Visit Global Toggle Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Accept Home Visit Bookings',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  subtitle: Text(
                    'Maximum travel radius: ${payload.maxRadiusKm} km',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  value: payload.homeVisitsEnabled,
                  activeThumbColor: const Color(0xFF0891B2),
                  onChanged: _busy
                      ? null
                      : (val) async {
                          setState(() => _busy = true);
                          try {
                            await ref
                                .read(doctorRepositoryProvider)
                                .updateLocationSettings(homeVisitsEnabled: val);
                            ref.invalidate(doctorLocationsProvider);
                          } catch (e) {
                            _showSnack(
                              ApiException.from(e).message,
                              error: true,
                            );
                          } finally {
                            if (mounted) setState(() => _busy = false);
                          }
                        },
                ),
              ),
              const SizedBox(height: 16),

              if (payload.locations.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        LucideIcons.mapPin,
                        size: 36,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'No Service Locations Added',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _showAddLocationSheet,
                        icon: const Icon(LucideIcons.plus, size: 16),
                        label: const Text('Add First Location'),
                      ),
                    ],
                  ),
                )
              else
                for (final loc in payload.locations)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: loc.isPrimary
                            ? const Color(0xFF0891B2)
                            : const Color(0xFFF1F5F9),
                        width: 1.3,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                loc.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            if (loc.isPrimary)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE0F2FE),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Primary',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0284C7),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [loc.address, loc.area, loc.city, loc.pincode]
                              .whereType<String>()
                              .where((s) => s.isNotEmpty)
                              .join(', '),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Coverage radius: ${loc.radiusKm} km',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0D9488),
                              ),
                            ),
                            Row(
                              children: [
                                if (!loc.isPrimary)
                                  TextButton(
                                    onPressed: () async {
                                      await ref
                                          .read(doctorRepositoryProvider)
                                          .setPrimaryLocation(loc.id);
                                      ref.invalidate(doctorLocationsProvider);
                                    },
                                    child: const Text('Set Primary'),
                                  ),
                                IconButton(
                                  icon: const Icon(
                                    LucideIcons.trash2,
                                    size: 16,
                                    color: Color(0xFFEF4444),
                                  ),
                                  onPressed: () async {
                                    await ref
                                        .read(doctorRepositoryProvider)
                                        .deleteLocation(loc.id);
                                    ref.invalidate(doctorLocationsProvider);
                                  },
                                ),
                              ],
                            ),
                          ],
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
      ),
    );
  }
}
