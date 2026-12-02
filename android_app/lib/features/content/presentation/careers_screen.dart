import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/api_error.dart';
import '../data/content_repository.dart';

class CareersScreen extends ConsumerStatefulWidget {
  const CareersScreen({super.key});

  @override
  ConsumerState<CareersScreen> createState() => _CareersScreenState();
}

class _CareersScreenState extends ConsumerState<CareersScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _collegeController = TextEditingController();
  final _councilController = TextEditingController();
  final _orgController = TextEditingController();
  final _supportingDocUrlController = TextEditingController();
  final _doctorCertUrlController = TextEditingController();
  final _resumeUrlController = TextEditingController();
  final _coverLetterController = TextEditingController();

  String _selectedPosition = 'Physiotherapist';
  String _selectedQualification = 'BPT (Bachelor of Physiotherapy)';
  String _selectedExperience = '1–3 Years';
  String _selectedJoining = 'Immediately';
  String _selectedDocType = 'Aadhaar Card';
  final Set<String> _selectedSpecializations = {'Orthopedic Physiotherapy'};
  bool _consent = false;
  bool _isLoading = false;
  bool _submitted = false;

  static const List<String> _positions = [
    'Physiotherapist',
    'Senior Physiotherapist',
    'Physiotherapy Intern',
    'Rehabilitation Therapist',
    'Sports Physiotherapist',
    'Pediatric Physiotherapist',
    'Other',
  ];

  static const List<String> _qualifications = [
    'BPT (Bachelor of Physiotherapy)',
    'MPT (Master of Physiotherapy)',
    'Diploma in Physiotherapy',
    'Certification Course',
    'Other',
  ];

  static const List<String> _experienceOptions = [
    'Fresher',
    '0–1 Year',
    '1–3 Years',
    '3–5 Years',
    '5+ Years',
  ];

  static const List<String> _joiningOptions = [
    'Immediately',
    'Within 15 Days',
    'Within 30 Days',
    '1–3 Months',
    'Other',
  ];

  static const List<String> _documentTypes = [
    'Aadhaar Card',
    'PAN Card',
    'Passport',
    'Voter ID',
    'Driving License',
    'Other',
  ];

  static const List<String> _specializations = [
    'Orthopedic Physiotherapy',
    'Neurological Rehabilitation',
    'Cardio-Pulmonary Therapy',
    'Sports Injury & Performance',
    "Women's Health Physiotherapy",
    'Pediatric Physiotherapy',
    'Geriatric Rehabilitation',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _collegeController.dispose();
    _councilController.dispose();
    _orgController.dispose();
    _supportingDocUrlController.dispose();
    _doctorCertUrlController.dispose();
    _resumeUrlController.dispose();
    _coverLetterController.dispose();
    super.dispose();
  }

  static bool _isValidHttpUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.hasAuthority;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSpecializations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one clinical specialization.')),
      );
      return;
    }
    if (!_consent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please accept the credentialing declaration to continue.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final cleanPhone = _phoneController.text
          .replaceAll(RegExp(r'[\s\-().]'), '')
          .replaceFirst(RegExp(r'^\+?91'), '')
          .replaceFirst(RegExp(r'^0'), '');

      final payload = <String, dynamic>{
        'fullName': _nameController.text.trim(),
        'email': _emailController.text.trim().toLowerCase(),
        'phone': cleanPhone,
        'position': _selectedPosition,
        'specialization': _selectedSpecializations.toList(),
        'qualification': _selectedQualification,
        if (_collegeController.text.trim().isNotEmpty) 'collegeName': _collegeController.text.trim(),
        'experience': _selectedExperience,
        if (_orgController.text.trim().isNotEmpty) 'currentOrganization': _orgController.text.trim(),
        if (_councilController.text.trim().isNotEmpty) 'certifications': 'OTPT Reg: ${_councilController.text.trim()}',
        if (_coverLetterController.text.trim().isNotEmpty) 'coverLetter': _coverLetterController.text.trim(),
        'joiningDate': _selectedJoining,
        'supportingDocType': _selectedDocType,
        'supportingDocUrl': _supportingDocUrlController.text.trim(),
        'doctorCertificateUrl': _doctorCertUrlController.text.trim(),
        if (_resumeUrlController.text.trim().isNotEmpty && _isValidHttpUrl(_resumeUrlController.text))
          'resumeUrl': _resumeUrlController.text.trim(),
        'consent': true,
      };

      final success = await ref.read(contentRepositoryProvider).submitCareerApplication(payload);

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _submitted = success;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      final message = ApiException.from(e).message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Join as a Physiotherapist'),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _submitted
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40),
                    const Icon(LucideIcons.award, color: AppColors.accentTeal, size: 72),
                    const SizedBox(height: 20),
                    Text('Application Submitted!', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 12),
                    const Text(
                      'Thank you for applying to PhysioPrime. Our clinical credentialing committee will review your registration and contact you within 48 hours for onboarding.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.bodyText, height: 1.5),
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: () => context.go('/'),
                      child: const Text('Back to Home'),
                    ),
                  ],
                )
              : Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Expand Your Clinical Practice', style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: 6),
                      const Text(
                        'Join Nagpur & Maharashtra\'s premier network of certified home and telehealth physiotherapists.',
                        style: TextStyle(color: AppColors.bodyText),
                      ),
                      const SizedBox(height: 24),

                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: 'Dr. Full Name *',
                          prefixIcon: const Icon(LucideIcons.user, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (v) => (v == null || v.trim().length < 2) ? 'Please enter your full name' : null,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: 'Email Address *',
                          prefixIcon: const Icon(LucideIcons.mail, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (v) => (v == null || !v.contains('@')) ? 'Please enter valid email' : null,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        decoration: InputDecoration(
                          labelText: '10-Digit Mobile Number *',
                          prefixIcon: const Icon(LucideIcons.phone, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (v) => (v == null || v.trim().length != 10) ? 'Enter valid 10-digit phone' : null,
                      ),
                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        initialValue: _selectedPosition,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Role / Position *',
                          prefixIcon: const Icon(LucideIcons.briefcase, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: _positions.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedPosition = v);
                        },
                      ),
                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        initialValue: _selectedQualification,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Highest Qualification *',
                          prefixIcon: const Icon(LucideIcons.graduationCap, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: _qualifications.map((q) => DropdownMenuItem(value: q, child: Text(q))).toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedQualification = v);
                        },
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _collegeController,
                        decoration: InputDecoration(
                          labelText: 'University / College Name *',
                          prefixIcon: const Icon(LucideIcons.building, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter college or institute name' : null,
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedExperience,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Experience *',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: _experienceOptions.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _selectedExperience = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedJoining,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Availability *',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: _joiningOptions.map((j) => DropdownMenuItem(value: j, child: Text(j))).toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _selectedJoining = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      Text('Clinical Specializations *', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _specializations.map((spec) {
                          final selected = _selectedSpecializations.contains(spec);
                          return FilterChip(
                            label: Text(spec, style: TextStyle(fontSize: 12, color: selected ? Colors.white : AppColors.headingText)),
                            selected: selected,
                            selectedColor: AppColors.primary,
                            checkmarkColor: Colors.white,
                            onSelected: (val) {
                              setState(() {
                                if (val) {
                                  _selectedSpecializations.add(spec);
                                } else {
                                  _selectedSpecializations.remove(spec);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),

                      TextFormField(
                        controller: _councilController,
                        decoration: InputDecoration(
                          labelText: 'State OTPT Registration Number *',
                          hintText: 'e.g. OT/PT-84920',
                          prefixIcon: const Icon(LucideIcons.fileCheck, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter registration number' : null,
                      ),
                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        initialValue: _selectedDocType,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Government ID Proof Type *',
                          prefixIcon: const Icon(LucideIcons.creditCard, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: _documentTypes.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedDocType = v);
                        },
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _supportingDocUrlController,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(
                          labelText: 'ID Proof Document Link (Drive / Cloud URL) *',
                          hintText: 'https://drive.google.com/...',
                          prefixIcon: const Icon(LucideIcons.link, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (v) => (v == null || !_isValidHttpUrl(v)) ? 'Enter a valid https:// document link' : null,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _doctorCertUrlController,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(
                          labelText: 'OTPT Certificate Link (Drive / Cloud URL) *',
                          hintText: 'https://drive.google.com/...',
                          prefixIcon: const Icon(LucideIcons.award, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (v) => (v == null || !_isValidHttpUrl(v)) ? 'Enter a valid https:// certificate link' : null,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _resumeUrlController,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(
                          labelText: 'Resume / CV Link (Optional)',
                          hintText: 'https://drive.google.com/...',
                          prefixIcon: const Icon(LucideIcons.fileText, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _coverLetterController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Clinical Summary / Cover Note (Optional)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 12),

                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.primary,
                        value: _consent,
                        onChanged: (v) => setState(() => _consent = v ?? false),
                        title: const Text(
                          'I confirm that all clinical qualifications and council credentials provided are authentic and consent to background verification.',
                          style: TextStyle(fontSize: 12.5, color: AppColors.bodyText),
                        ),
                      ),
                      const SizedBox(height: 20),

                      ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: AppColors.primary,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Submit Application', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
