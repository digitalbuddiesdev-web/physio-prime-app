import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/content_repository.dart';

class CaretakerServiceOption {
  final String value;
  final String label;
  final String subtitle;
  final IconData icon;

  const CaretakerServiceOption({
    required this.value,
    required this.label,
    required this.subtitle,
    required this.icon,
  });
}

class CaretakerScreen extends ConsumerStatefulWidget {
  final String? initialServiceType;

  const CaretakerScreen({
    super.key,
    this.initialServiceType,
  });

  static const List<CaretakerServiceOption> serviceOptions = [
    CaretakerServiceOption(
      value: 'Caretaker',
      label: 'Elderly Caretaker',
      subtitle: '12/24-hr daily living & mobility support',
      icon: LucideIcons.heartHandshake,
    ),
    CaretakerServiceOption(
      value: 'Nursing Care',
      label: 'Nursing Care',
      subtitle: 'Post-ICU, vitals, wound & catheter care',
      icon: LucideIcons.stethoscope,
    ),
    CaretakerServiceOption(
      value: 'Occupational Therapist',
      label: 'Occupational Therapy',
      subtitle: 'Fine motor & daily independence rehab',
      icon: LucideIcons.handHeart,
    ),
    CaretakerServiceOption(
      value: 'Speech Therapist',
      label: 'Speech Therapy',
      subtitle: 'Speech, swallowing & neuro-recovery',
      icon: LucideIcons.messageCircleHeart,
    ),
  ];

  static String normalizeServiceType(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Caretaker';
    final normalized = raw.trim().toLowerCase();
    for (final opt in serviceOptions) {
      if (opt.value.toLowerCase() == normalized ||
          opt.label.toLowerCase() == normalized) {
        return opt.value;
      }
    }
    if (normalized.contains('nurs')) return 'Nursing Care';
    if (normalized.contains('occupational')) return 'Occupational Therapist';
    if (normalized.contains('speech')) return 'Speech Therapist';
    return 'Caretaker';
  }

  @override
  ConsumerState<CaretakerScreen> createState() => _CaretakerScreenState();
}

class _CaretakerScreenState extends ConsumerState<CaretakerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _messageController = TextEditingController();
  late String _selectedServiceType;
  late bool _showAllServiceOptions = widget.initialServiceType == null;
  String _selectedShift = 'Full-Time (24 Hrs)';
  bool _isLoading = false;
  bool _submitted = false;

  static const List<String> _shiftOptions = [
    'Day Shift (12 Hrs)',
    'Night Shift (12 Hrs)',
    'Full-Time (24 Hrs)',
    'Hourly / Per-Session',
  ];

  @override
  void initState() {
    super.initState();
    _selectedServiceType =
        CaretakerScreen.normalizeServiceType(widget.initialServiceType);
    final user = ref.read(authStateProvider).user;
    if (user != null) {
      if ((user.fullName ?? '').trim().isNotEmpty) {
        _nameController.text = user.fullName!.trim();
      }
      if ((user.phone ?? '').trim().isNotEmpty) {
        _phoneController.text = user.phone!.trim();
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final rawNotes = _messageController.text.trim();
    final composedMessage = '[$_selectedShift] $rawNotes';

    try {
      final success = await ref
          .read(contentRepositoryProvider)
          .submitCaretakerInquiry(
            name: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
            serviceType: _selectedServiceType,
            message: composedMessage,
          );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _submitted = success;
      });
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not confirm your request right now. Please try again.',
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Submission failed. Please check your connection and try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFB),
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Home Caretaker & Nursing',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.headingText,
            letterSpacing: -0.2,
          ),
        ),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: _submitted ? _buildSuccessState(context) : _buildForm(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessState(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0D9488), Color(0xFF0891B2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.heartHandshake,
              color: Colors.white,
              size: 36,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Care Inquiry Received',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.headingText,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Our clinical care coordinator will call you within 2 business hours to assess patient needs and match a verified $_selectedServiceType specialist.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: AppColors.bodyText,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDFA),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCCFBF1)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  LucideIcons.clock,
                  size: 16,
                  color: Color(0xFF0D9488),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Selected: $_selectedServiceType • $_selectedShift',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F766E),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Back to Home',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Showcase Banner inside Modal
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF134E4A), Color(0xFF0E7490)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x260E7490),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.shieldCheck,
                        size: 13,
                        color: Color(0xFF5EEAD4),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'VERIFIED HOME CARE TEAM',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: const Color(0xFFCCFBF1),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Compassionate Home Caretaker & Clinical Attendants',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.25,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Background-verified, police-cleared, and medically trained specialists for elderly, post-surgical, and bedridden recovery at home.',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: const Color(0xFFD1FAE5),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: const [
                    _TrustPill(icon: LucideIcons.badgeCheck, label: 'Police Cleared'),
                    _TrustPill(icon: LucideIcons.stethoscope, label: 'Clinically Trained'),
                    _TrustPill(icon: LucideIcons.phoneCall, label: '2-Hr Callback'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Service Selection (compact selected row when pre-selected, expandable to all 4)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Care Service',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.headingText,
                ),
              ),
              if (!_showAllServiceOptions)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () =>
                      setState(() => _showAllServiceOptions = true),
                  child: const Text(
                    'Change service',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0891B2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Column(
            children: (_showAllServiceOptions
                    ? CaretakerScreen.serviceOptions
                    : CaretakerScreen.serviceOptions
                        .where((o) => o.value == _selectedServiceType))
                .map((opt) {
              final isSelected = _selectedServiceType == opt.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => setState(() {
                    _selectedServiceType = opt.value;
                    if (widget.initialServiceType != null) {
                      _showAllServiceOptions = false;
                    }
                  }),
                  borderRadius: BorderRadius.circular(16),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFECFEFF) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF0891B2)
                            : const Color(0xFFE2E8F0),
                        width: isSelected ? 1.6 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF0891B2)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            opt.icon,
                            size: 19,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                opt.label,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.headingText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                opt.subtitle,
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: AppColors.bodyText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          isSelected
                              ? LucideIcons.circleCheck
                              : LucideIcons.circle,
                          size: 19,
                          color: isSelected
                              ? const Color(0xFF0891B2)
                              : const Color(0xFFCBD5E1),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Shift / Schedule Preference
          Text(
            'Preferred Care Schedule',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.headingText,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _shiftOptions.map((shift) {
              final selected = _selectedShift == shift;
              return ChoiceChip(
                label: Text(shift),
                selected: selected,
                showCheckmark: false,
                selectedColor: const Color(0xFF0891B2),
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: selected
                      ? const Color(0xFF0891B2)
                      : const Color(0xFFE2E8F0),
                ),
                labelStyle: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.headingText,
                ),
                onSelected: (val) {
                  if (val) setState(() => _selectedShift = shift);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 18),

          // Patient Details Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildFieldLabel('Patient or Guardian Name'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    hint: 'e.g. Anil Deshmukh',
                    icon: LucideIcons.user,
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Please enter name' : null,
                ),
                const SizedBox(height: 16),

                _buildFieldLabel('Contact Phone Number'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    hint: '10-digit mobile number',
                    icon: LucideIcons.phone,
                  ),
                  validator: (v) {
                    final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                    return digits.length < 10
                        ? 'Enter a valid 10-digit phone number'
                        : null;
                  },
                ),
                const SizedBox(height: 16),

                _buildFieldLabel('Patient Condition & Care Requirements'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _messageController,
                  maxLines: 3,
                  decoration: _inputDecoration(
                    hint:
                        'Share patient age, mobility status, post-surgery needs, or area in city...',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Please describe care requirements'
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Submit CTA Button
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0D9488), Color(0xFF0891B2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330891B2),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Request Free Care Assessment',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          LucideIcons.arrowRight,
                          size: 18,
                          color: Colors.white,
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.headingText,
      ),
    );
  }

  InputDecoration _inputDecoration({required String hint, IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(
        fontSize: 13,
        color: const Color(0xFF94A3B8),
      ),
      prefixIcon: icon != null
          ? Icon(icon, size: 18, color: const Color(0xFF64748B))
          : null,
      filled: true,
      fillColor: const Color(0xFFF8FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFF0891B2), width: 1.5),
      ),
    );
  }
}

class _TrustPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TrustPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xFF5EEAD4)),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
