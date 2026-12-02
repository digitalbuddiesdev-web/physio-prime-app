import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/services/onboarding_service.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../../auth/providers/doctor_auth_provider.dart';
import '../data/doctor_repository.dart';
import '../domain/doctor_models.dart';
import '../providers/doctor_portal_providers.dart';

class DoctorProfileScreen extends ConsumerStatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  ConsumerState<DoctorProfileScreen> createState() =>
      _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends ConsumerState<DoctorProfileScreen> {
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

  Future<void> _showEditProfileSheet(DoctorProfileModel doc) async {
    final nameCtrl = TextEditingController(text: doc.name);
    final phoneCtrl = TextEditingController(text: doc.phone ?? '');
    final bioCtrl = TextEditingController(text: doc.bio);
    final expYearsCtrl = TextEditingController(text: '${doc.experienceYears}');
    final regNumCtrl =
        TextEditingController(text: doc.registrationNumber ?? '');
    final regCouncilCtrl =
        TextEditingController(text: doc.registrationCouncil ?? '');
    final upiCtrl =
        TextEditingController(text: doc.payoutDetails.upiId ?? '');
    final bankHolderCtrl =
        TextEditingController(text: doc.payoutDetails.bank?.holder ?? '');
    final bankAcctCtrl = TextEditingController(
      text: doc.payoutDetails.bank?.accountNumber ?? '',
    );
    final bankIfscCtrl =
        TextEditingController(text: doc.payoutDetails.bank?.ifsc ?? '');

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
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.85,
              maxChildSize: 0.95,
              minChildSize: 0.5,
              builder: (_, scrollCtrl) => ListView(
                controller: scrollCtrl,
                padding: EdgeInsets.fromLTRB(
                  20,
                  18,
                  20,
                  28 + MediaQuery.of(ctx).viewInsets.bottom,
                ),
                children: [
                  const Text(
                    'Edit Clinical Profile & Payout Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Mobile Number',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: expYearsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Experience (Years)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: bioCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Clinical Bio & Summary',
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Medical Registration',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: regNumCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Registration No.',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: regCouncilCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Medical Council',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Payout Settlement Account (UPI / Bank)',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: upiCtrl,
                    decoration: const InputDecoration(
                      labelText: 'UPI ID (e.g. doctor@upi)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: bankHolderCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Bank Account Holder Name',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: bankAcctCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Account Number',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: bankIfscCtrl,
                          decoration: const InputDecoration(
                            labelText: 'IFSC Code',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0891B2),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: saving
                        ? null
                        : () async {
                            setSheetState(() => saving = true);
                            try {
                              final patch = <String, dynamic>{
                                if (nameCtrl.text.trim().length >= 2)
                                  'name': nameCtrl.text.trim(),
                                'phone': phoneCtrl.text.trim().isEmpty
                                    ? null
                                    : phoneCtrl.text.trim(),
                                'bio': bioCtrl.text.trim(),
                                if (int.tryParse(expYearsCtrl.text.trim()) !=
                                    null)
                                  'experienceYears':
                                      int.parse(expYearsCtrl.text.trim()),
                                'registration': {
                                  'number': regNumCtrl.text.trim(),
                                  'council': regCouncilCtrl.text.trim(),
                                },
                                'payoutDetails': {
                                  'upiId': upiCtrl.text.trim().isEmpty
                                      ? null
                                      : upiCtrl.text.trim(),
                                  'bank': {
                                    'holder': bankHolderCtrl.text.trim(),
                                    'accountNumber': bankAcctCtrl.text.trim(),
                                    'ifsc': bankIfscCtrl.text.trim(),
                                  },
                                },
                              };
                              await ref
                                  .read(doctorRepositoryProvider)
                                  .updateProfile(patch);
                              ref.invalidate(doctorProfileProvider);
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                              _showSnack('Doctor profile updated!');
                            } catch (e) {
                              setSheetState(() => saving = false);
                              _showSnack(
                                ApiException.from(e).message,
                                error: true,
                              );
                            }
                          },
                    child: const Text('Save Profile Changes'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(doctorProfileProvider);
    final auth = ref.watch(doctorAuthProvider);
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: const FrostedGlassAppBar(
        title: Text('Doctor Profile'),
      ),
      body: profileAsync.when(
        data: (doc) {
          final name = doc?.name ?? auth.user?.name ?? 'Doctor';
          final email = auth.user?.email ?? '';

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20, topPadding + 12, 20, 120),
            children: [
              // 1. Doctor Header Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        ClipOval(
                          child: doc?.photo != null && doc!.photo!.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: doc.photo!,
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  width: 64,
                                  height: 64,
                                  color: const Color(0xFFE0F2FE),
                                  child: const Icon(
                                    LucideIcons.stethoscope,
                                    color: Color(0xFF0284C7),
                                    size: 28,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  if (doc?.verified == true) ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 17,
                                      color: Color(0xFF0891B2),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                doc?.specialty ?? 'Consultant Physiotherapist',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF0891B2),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (email.isNotEmpty)
                                Text(
                                  email,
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
                    if (doc != null)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _showEditProfileSheet(doc),
                          icon: const Icon(LucideIcons.pencil, size: 15),
                          label: const Text(
                            'Edit Profile & Payout Bank/UPI',
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Practice Settings Shortcuts
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        LucideIcons.clock,
                        color: Color(0xFF0891B2),
                      ),
                      title: const Text(
                        'Weekly Schedule Windows',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Configure consultation hours & max patients',
                      ),
                      trailing: const Icon(LucideIcons.chevronRight, size: 18),
                      onTap: () => context.push('/schedule'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        LucideIcons.mapPin,
                        color: Color(0xFF0D9488),
                      ),
                      title: const Text(
                        'Service Locations & Radius',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Manage home-visit coverage areas',
                      ),
                      trailing: const Icon(LucideIcons.chevronRight, size: 18),
                      onTap: () => context.push('/locations'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        LucideIcons.bellRing,
                        color: Color(0xFF0284C7),
                      ),
                      title: const Text(
                        'Test System Push Notification',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Send a live test clinical alert to your device tray',
                      ),
                      onTap: () async {
                        final push = ref.read(pushNotificationServiceProvider);
                        await push.ensurePermission();
                        await push.showPushNotification(
                          id: 8801,
                          title: 'PhysioPrime Doctor Alert Active',
                          body:
                              'Real-time booking, session OTP, and payout notifications are active.',
                        );
                        _showSnack(
                          'Test notification sent to your Android system tray!',
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        LucideIcons.compass,
                        color: Color(0xFF0891B2),
                      ),
                      title: const Text(
                        'Replay Doctor Portal Tour',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Walk through the 4-step spotlight guide again',
                      ),
                      onTap: () async {
                        await ref
                            .read(onboardingServiceProvider)
                            .resetCoachMarks();
                        if (!context.mounted) return;
                        context.go('/?tour=true');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. Sign Out Button
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFFECACA)),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () async {
                  await ref.read(doctorAuthProvider.notifier).logout();
                  if (!context.mounted) return;
                  context.go('/login');
                },
                icon: const Icon(LucideIcons.logOut, size: 18),
                label: const Text(
                  'Sign Out of Doctor Portal',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: Color(0xFF0891B2)),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(e.toString()),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.invalidate(doctorProfileProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
