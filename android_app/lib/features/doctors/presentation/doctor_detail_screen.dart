import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/ist_time.dart';
import '../../../core/widgets/fluid_pressable.dart';
import '../../../core/widgets/state_views.dart';
import '../../booking/domain/slot_model.dart';
import '../../booking/providers/booking_provider.dart';
import '../domain/doctor_model.dart';
import '../domain/review_model.dart';
import '../providers/doctors_provider.dart';
import 'widgets/doctor_card.dart';

String? resolveConsultationMode({
  required String? current,
  required bool homeEnabled,
  required bool onlineEnabled,
}) {
  if (current == 'home' && homeEnabled) return 'home';
  if (current == 'online' && onlineEnabled) return 'online';
  if (onlineEnabled) return 'online';
  if (homeEnabled) return 'home';
  return null;
}

/// Doctor Profile & Detail Screen matching the modern clinical design specification.
/// Features:
/// 1. Soft Cyan Hero Header with doctor cutout and 3 vertical teal stat badges (Patients, Experience, Ratings).
/// 2. Header with Doctor Name, Rating Star, Specialty & Distance.
/// 3. 4 Rounded Quick Action Cards: Call, Message, Direction, Share.
/// 4. 3 Navigation Tabs with smooth underline indicator: About Doctor, Book Appointment, Reviews.
/// 5. Horizontal 14-day Schedule Date picker, time slot chips, and solid teal "Book Appointment" CTA button.
class DoctorDetailScreen extends ConsumerStatefulWidget {
  final String slug;
  final DoctorModel? doctor;

  const DoctorDetailScreen({
    super.key,
    required this.slug,
    this.doctor,
  });

  @override
  ConsumerState<DoctorDetailScreen> createState() => _DoctorDetailScreenState();
}

class _DoctorDetailScreenState extends ConsumerState<DoctorDetailScreen> {
  int _selectedTabIndex = 1; // Default to 'Book Appointment' matching reference screenshot
  int _selectedDateIndex = 0; // Default to today in IST
  SlotModel? _selectedSlotModel;
  String _selectedMode = 'home';
  DoctorCategoryOption? _selectedCategoryOption;
  bool _bioExpanded = false;
  bool _showAllExpertise = false;
  bool _coverageExpanded = false;
  final GlobalKey _modeSectionKey = GlobalKey();
  final GlobalKey _slotsSectionKey = GlobalKey();

  late final List<DateTime> _upcomingDates;

  @override
  void initState() {
    super.initState();
    final today = IstTime.today();
    _upcomingDates = List.generate(14, (i) => today.add(Duration(days: i)));
  }

  String _resolveContactPhone(DoctorModel doc) {
    final clinic = doc.clinicNumber?.trim();
    if (doc.clinicVisitsEnabled && clinic != null && clinic.isNotEmpty) {
      return clinic.startsWith('+') ? clinic : '+91${clinic.replaceAll(RegExp(r'\D'), '')}';
    }
    return ApiConstants.supportPhone;
  }

  Future<void> _handleCall(DoctorModel doc) async {
    final phoneNumber = _resolveContactPhone(doc);
    final phoneUri = 'tel:$phoneNumber';
    try {
      final uri = Uri.parse(phoneUri);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else if (mounted) {
        _showSnack('Contact number: $phoneNumber');
      }
    } catch (_) {
      if (mounted) _showSnack('Contact number: $phoneNumber');
    }
  }

  Future<void> _handleMessage(DoctorModel doc) async {
    final phoneDigits = _resolveContactPhone(doc).replaceAll(RegExp(r'\D'), '');
    final url = 'https://wa.me/$phoneDigits?text=${Uri.encodeComponent('Hi, I would like to consult with ${doc.name} on PhysioPrime.')}';
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        _showSnack('Opening WhatsApp support for ${doc.name}');
      }
    } catch (_) {
      if (mounted) _showSnack('Opening WhatsApp support for ${doc.name}');
    }
  }

  Future<void> _handleDirection(DoctorModel doc) async {
    final query = doc.location.displayString;
    final url = 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('PhysioPrime $query')}';
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        _showSnack('Clinic location: $query');
      }
    } catch (_) {
      if (mounted) _showSnack('Clinic location: $query');
    }
  }

  void _handleShare(DoctorModel doc) {
    Clipboard.setData(ClipboardData(text: 'Consult with ${doc.name} (${doc.specialty}) on PhysioPrime: https://www.physio-prime.in/doctors/${doc.slug}'));
    _showSnack('Doctor profile link copied to clipboard!');
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _selectCustomDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _upcomingDates[_selectedDateIndex],
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: Color(0xFF0F172A),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final existingIndex = _upcomingDates.indexWhere(
        (d) => d.year == picked.year && d.month == picked.month && d.day == picked.day,
      );
      if (existingIndex != -1) {
        setState(() {
          _selectedDateIndex = existingIndex;
          _selectedSlotModel = null;
        });
      } else {
        setState(() {
          _upcomingDates.insert(0, picked);
          _selectedDateIndex = 0;
          _selectedSlotModel = null;
        });
      }
    }
  }

  void _proceedToBooking(DoctorModel doc, SlotModel? activeSlot) {
    if (_selectedTabIndex != 1) {
      setState(() => _selectedTabIndex = 1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _validateAndProceedOnBookingTab(doc, activeSlot);
      });
      return;
    }
    _validateAndProceedOnBookingTab(doc, activeSlot);
  }

  void _validateAndProceedOnBookingTab(
    DoctorModel doc,
    SlotModel? activeSlot,
  ) {
    if (_selectedMode.isEmpty ||
        (_selectedMode == 'home' && !doc.homeVisitsEnabled) ||
        (_selectedMode == 'online' && !doc.onlineVisitsEnabled)) {
      final ctx = _modeSectionKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      showAppSnack(
        context,
        'Please choose your preferred consultation mode first.',
        error: true,
      );
      return;
    }

    if (activeSlot == null) {
      final ctx = _slotsSectionKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      showAppSnack(
        context,
        'Please choose a preferred date & time slot first.',
        error: true,
      );
      return;
    }

    final selectedDate = _upcomingDates[_selectedDateIndex];
    final activeHomeFee = _selectedCategoryOption != null
        ? _selectedCategoryOption!.feeHome
        : doc.fees.home;
    final activeOnlineFee = _selectedCategoryOption != null
        ? _selectedCategoryOption!.feeOnline
        : doc.fees.online;
    final activeFee = _selectedMode == 'home' ? activeHomeFee : activeOnlineFee;

    context.push(
      '/booking-flow',
      extra: {
        'initialStep': 4,
        'doctor': doc,
        'mode': _selectedMode,
        'selectedDate': selectedDate,
        'selectedSlot': activeSlot,
        'categoryId': _selectedCategoryOption?.categoryId ??
            (doc.categoryOptions.isNotEmpty
                ? doc.categoryOptions.first.categoryId
                : null),
        'categoryTitle': _selectedCategoryOption?.title ??
            (doc.categoryOptions.isNotEmpty
                ? doc.categoryOptions.first.title
                : null),
        'fee': activeFee,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(doctorDetailProvider(widget.slug));
    final reviewsAsync = ref.watch(doctorReviewsProvider(widget.slug));
    final doc = widget.doctor ?? detailAsync.valueOrNull;

    if (doc != null && doc.categoryOptions.isNotEmpty) {
      if (_selectedCategoryOption == null ||
          !doc.categoryOptions.any((c) => c.categoryId == _selectedCategoryOption!.categoryId)) {
        _selectedCategoryOption = doc.categoryOptions.first;
      }
    }

    if (doc == null && detailAsync.isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (doc == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(title: const Text('Doctor Profile')),
        body: const Center(child: Text('Doctor profile could not be loaded.')),
      );
    }

    _selectedMode = resolveConsultationMode(
      current: _selectedMode,
      homeEnabled: doc.homeVisitsEnabled,
      onlineEnabled: doc.onlineVisitsEnabled,
    ) ?? '';

    final activeHomeFee = _selectedCategoryOption != null
        ? _selectedCategoryOption!.feeHome
        : doc.fees.home;
    final activeOnlineFee = _selectedCategoryOption != null
        ? _selectedCategoryOption!.feeOnline
        : doc.fees.online;
    final activeFee = _selectedMode == 'home' ? activeHomeFee : activeOnlineFee;
    final selectedDate = _upcomingDates[_selectedDateIndex];
    final stickySlotsAsync = ref.watch(
      slotAvailabilityProvider(
        SlotQuery(doctorSlug: doc.slug, date: IstTime.apiDate(selectedDate)),
      ),
    );
    final stickyAvailable = stickySlotsAsync.valueOrNull?.windows
            .where((w) => w.available)
            .toList() ??
        const <SlotModel>[];
    final stickyEffectiveSlot = (_selectedSlotModel != null &&
            stickyAvailable.any((w) => w.slot == _selectedSlotModel!.slot))
        ? _selectedSlotModel
        : (stickyAvailable.isNotEmpty ? stickyAvailable.first : null);

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: _buildStickyBookBar(
        context,
        doc,
        activeFee,
        stickyEffectiveSlot,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                // 1. Hero Header Area (Soft Cyan Background + Doctor Cutout + 3 Stat Badges)
                _buildHeroHeader(context, doc),

                // 2. Main Profile Content Sheet (White surface with rounded top)
                _buildProfileContent(context, doc, reviewsAsync),
              ],
            ),
          ),

          // Custom Top App Bar (Back Arrow & More Menu)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.chevronLeft, color: Color(0xFF0F172A), size: 24),
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/doctors');
                      }
                    },
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.moreVertical, color: Color(0xFF0F172A), size: 22),
                    onPressed: () => _handleShare(doc),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 1. HERO HEADER (Framed portrait, identity & compact 3-stat strip)
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildHeroHeader(BuildContext context, DoctorModel doc) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topPadding + 54, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEBF8FA),
            Color(0xFFDFF5F8),
            Color(0xFFD5F0F5),
          ],
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Framed Portrait Image (BoxFit.cover, white ring & soft shadow)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x220891B2),
                      blurRadius: 18,
                      offset: Offset(0, 7),
                    ),
                  ],
                ),
                child: DoctorPortraitImage(
                  photo: doc.photo,
                  width: 116,
                  height: 134,
                  borderRadius: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            doc.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                              letterSpacing: -0.3,
                              height: 1.18,
                            ),
                          ),
                        ),
                        if (doc.verified) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified_rounded,
                            size: 18,
                            color: Color(0xFF0891B2),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      doc.specialty,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF0E7490),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          LucideIcons.mapPin,
                          size: 13,
                          color: Color(0xFF475569),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            doc.distanceDisplay,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildCompactStatPill(
                  icon: doc.patientsTreated > 0
                      ? LucideIcons.users
                      : LucideIcons.badgeCheck,
                  value: doc.patientsTreated > 0
                      ? '${doc.patientsTreated}+'
                      : 'Verified',
                  label: doc.patientsTreated > 0 ? 'Patients' : 'Clinician',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCompactStatPill(
                  icon: LucideIcons.award,
                  value:
                      '${doc.experienceYears > 0 ? doc.experienceYears : 5}+ Yrs',
                  label: 'Experience',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCompactStatPill(
                  icon: LucideIcons.star,
                  value: doc.ratingDisplay,
                  label: 'Rating',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactStatPill({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCBEBF0)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 15, color: const Color(0xFF0891B2)),
          const SizedBox(width: 6),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 2. MAIN PROFILE CONTENT SHEET (White rounded container)
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildProfileContent(
    BuildContext context,
    DoctorModel doc,
    AsyncValue<List<ReviewModel>> reviewsAsync,
  ) {
    return Transform.translate(
      offset: const Offset(0, -16),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [
            BoxShadow(
              color: Color(0x0A0F172A),
              blurRadius: 20,
              offset: Offset(0, -6),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Quick Action Buttons (Call, Message, Direction, Share)
            Row(
              children: [
                Expanded(
                  child: _buildQuickActionButton(
                    icon: LucideIcons.phone,
                    label: 'Call',
                    onTap: () => _handleCall(doc),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildQuickActionButton(
                    icon: LucideIcons.messageSquare,
                    label: 'Message',
                    onTap: () => _handleMessage(doc),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildQuickActionButton(
                    icon: LucideIcons.map,
                    label: 'Direction',
                    onTap: () => _handleDirection(doc),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildQuickActionButton(
                    icon: LucideIcons.share2,
                    label: 'Share',
                    onTap: () => _handleShare(doc),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Row 4: 3 Navigation Tabs (About Doctor, Book Appointment, Reviews)
            _buildTabBar(),
            const SizedBox(height: 20),

            // Row 5: Tab Body
            if (_selectedTabIndex == 1)
              _buildTabBookAppointment(doc)
            else if (_selectedTabIndex == 0)
              _buildTabAboutDoctor(doc)
            else
              _buildTabReviews(doc, reviewsAsync),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 3. QUICK ACTION BUTTON (Call, Message, Direction, Share)
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return FluidPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDFA), // Calming soft mint/cyan
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: AppColors.primary),
            const SizedBox(height: 7),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 4. TAB BAR (About Doctor, Book Appointment, Reviews)
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildTabBar() {
    final tabs = ['About Doctor', 'Book Appointment', 'Reviews'];

    return Column(
      children: [
        Row(
          children: List.generate(tabs.length, (index) {
            final isSelected = _selectedTabIndex == index;
            return Expanded(
              child: FluidPressable(
                onTap: () => setState(() => _selectedTabIndex = index),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        tabs[index],
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? AppColors.primary : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
        Container(height: 1, color: const Color(0xFFF1F5F9)),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 5. TAB 1: BOOK APPOINTMENT (Matches website screenshot)
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildTabBookAppointment(DoctorModel doc) {
    final activeHomeFee = _selectedCategoryOption != null ? _selectedCategoryOption!.feeHome : doc.fees.home;
    final activeOnlineFee = _selectedCategoryOption != null ? _selectedCategoryOption!.feeOnline : doc.fees.online;
    final selectedDate = _upcomingDates[_selectedDateIndex];
    final slotsAsync = ref.watch(
      slotAvailabilityProvider(SlotQuery(doctorSlug: doc.slug, date: IstTime.apiDate(selectedDate))),
    );
    final availableWindows = slotsAsync.valueOrNull?.windows.where((w) => w.available).toList() ?? const <SlotModel>[];
    final effectiveSlot = (_selectedSlotModel != null &&
            availableWindows.any((w) => w.slot == _selectedSlotModel!.slot))
        ? _selectedSlotModel
        : (availableWindows.isNotEmpty ? availableWindows.first : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Consultation Fee By Speciality (only show when multiple specialties exist)
        if (doc.categoryOptions.length > 1) ...[
          _buildConsultationFeeBySpeciality(doc),
          const SizedBox(height: 20),
        ],

        // 2. Consultation Mode Selection
        Text(
          'Consultation Mode',
          key: _modeSectionKey,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            if (doc.homeVisitsEnabled)
              Expanded(
                child: _buildModeCard(
                  title: 'Home Visit',
                  fee: '₹${activeHomeFee.toInt()}',
                  icon: LucideIcons.home,
                  isSelected: _selectedMode == 'home',
                  onTap: () => setState(() => _selectedMode = 'home'),
                ),
              ),
            if (doc.homeVisitsEnabled && doc.onlineVisitsEnabled) const SizedBox(width: 12),
            if (doc.onlineVisitsEnabled)
              Expanded(
                child: _buildModeCard(
                  title: 'Online Video',
                  fee: '₹${activeOnlineFee.toInt()}',
                  icon: LucideIcons.video,
                  isSelected: _selectedMode == 'online',
                  onTap: () => setState(() => _selectedMode = 'online'),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),

        // 3. Schedule Date Header + Calendar Icon Picker
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Schedule Date',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
              ),
            ),
            FluidPressable(
              onTap: () => _selectCustomDate(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Icon(LucideIcons.calendar, size: 18, color: Color(0xFF0F172A)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Horizontal Date Selector (14 upcoming days)
        SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _upcomingDates.length,
            itemBuilder: (context, index) {
              final date = _upcomingDates[index];
              final isSelected = _selectedDateIndex == index;
              final dayNum = DateFormat('dd').format(date);
              final dayName = DateFormat('EEE').format(date);

              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: FluidPressable(
                  onTap: () => setState(() {
                    _selectedDateIndex = index;
                    _selectedSlotModel = null;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 62,
                    height: 78,
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : const Color(0xFFE2E8F0),
                        width: 1,
                      ),
                      boxShadow: isSelected
                          ? const [
                              BoxShadow(
                                color: Color(0x330891B2),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          dayNum,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          dayName,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: isSelected ? Colors.white : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),

        // 4. Live Time Slots Section (GET /doctors/:slug/slots)
        Text(
          'Select Time Window',
          key: _slotsSectionKey,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        slotsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.5)),
          ),
          error: (_, _) => Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              'Tap "Book Appointment" below to choose your preferred time window.',
              style: GoogleFonts.inter(fontSize: 12.5, color: const Color(0xFF64748B)),
            ),
          ),
          data: (availability) {
            if (availability.windows.isEmpty || !availability.hasAnyAvailable) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(LucideIcons.calendarX, size: 18, color: Color(0xFFD97706)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'No open slots on this date. Please select the next date above.',
                        style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600, color: const Color(0xFF92400E)),
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: availability.windows.map((slot) {
                final isSelected = effectiveSlot?.slot == slot.slot && slot.available;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FluidPressable(
                    onTap: slot.available ? () => setState(() => _selectedSlotModel = slot) : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: !slot.available
                            ? const Color(0xFFF8FAFC)
                            : (isSelected ? const Color(0xFFF0FDFA) : Colors.white),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : const Color(0xFFE2E8F0),
                          width: isSelected ? 1.6 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.clock,
                            size: 16,
                            color: !slot.available
                                ? const Color(0xFF94A3B8)
                                : (isSelected ? AppColors.primary : const Color(0xFF64748B)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  slot.displayTitle,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: !slot.available ? const Color(0xFF94A3B8) : const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  slot.timeRange,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: !slot.available ? const Color(0xFFCBD5E1) : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: !slot.available
                                  ? const Color(0xFFF1F5F9)
                                  : (isSelected ? AppColors.primary : const Color(0xFFECFDF5)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              !slot.available ? 'Full' : '${slot.availableSpots} spots',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: !slot.available
                                    ? const Color(0xFF94A3B8)
                                    : (isSelected ? Colors.white : const Color(0xFF059669)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 24),

        // 5. Home Visit Coverage
        _buildHomeVisitCoverage(doc),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildStickyBookBar(
    BuildContext context,
    DoctorModel doc,
    num activeFee,
    SlotModel? effectiveSlot,
  ) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + bottomPad),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF1F5F9), width: 1.2)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 14,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF009AA6), Color(0xFF26B4BD)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33009AA6),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20),
          ),
          onPressed: () => _proceedToBooking(doc, effectiveSlot),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Book Appointment',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                '₹${activeFee.toInt()}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// CONSULTATION FEE BY SPECIALITY (Directly matching media_1795114387558_b0efb712.jpg)
  Widget _buildConsultationFeeBySpeciality(DoctorModel doc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.fileText, size: 16, color: Color(0xFF0891B2)),
              const SizedBox(width: 8),
              Text(
                'CONSULTATION FEE BY SPECIALITY',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0891B2),
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Column(
            children: doc.categoryOptions.map((option) {
              final isSelected = _selectedCategoryOption?.categoryId == option.categoryId;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FluidPressable(
                  onTap: () => setState(() => _selectedCategoryOption = option),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFF0FDFA) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF0891B2) : const Color(0xFFE2E8F0),
                        width: isSelected ? 1.5 : 1.0,
                      ),
                      boxShadow: isSelected
                          ? const [
                              BoxShadow(
                                color: Color(0x140891B2),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              )
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            option.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        Text(
                          'Home ₹${option.feeHome.toInt()} · Video ₹${option.feeOnline.toInt()}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? const Color(0xFF0891B2) : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  /// Home Visit Coverage (Directly matching media_1795114387558_b0efb712.jpg)
  Widget _buildHomeVisitCoverage(DoctorModel doc) {
    final areas = doc.serviceLocations.where((l) => l.area != null && l.area!.isNotEmpty).map((l) => l.area!).toSet().toList();
    if (areas.isEmpty && doc.location.area != null && doc.location.area!.isNotEmpty) {
      areas.add(doc.location.area!);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _coverageExpanded = !_coverageExpanded),
            borderRadius: BorderRadius.circular(10),
            child: Row(
              children: [
                const Icon(LucideIcons.mapPin, size: 16, color: Color(0xFF0891B2)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    areas.isNotEmpty
                        ? 'Home Visit Coverage (${areas.length} areas) · Online Pan-India'
                        : 'Online Consultation (Pan-India)',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
                Icon(
                  _coverageExpanded
                      ? LucideIcons.chevronUp
                      : LucideIcons.chevronDown,
                  size: 16,
                  color: const Color(0xFF64748B),
                ),
              ],
            ),
          ),
          if (_coverageExpanded) ...[
            if (areas.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: areas.map((area) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDFA),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFCCFBF1)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.home, size: 12, color: Color(0xFF0891B2)),
                        const SizedBox(width: 5),
                        Text(
                          area,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF0F766E),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(LucideIcons.globe, size: 14, color: Color(0xFF0891B2)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Online (Pan-India) — available anywhere in India',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF0F766E),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildModeCard({
    required String title,
    required String fee,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return FluidPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0FDFA) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: isSelected ? AppColors.primary : const Color(0xFF64748B)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    fee,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 6. TAB 0: ABOUT DOCTOR
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildTabAboutDoctor(DoctorModel doc) {
    final bioText = doc.bio.isNotEmpty
        ? doc.bio
        : 'Dr. ${doc.name} is a certified physiotherapy clinician with extensive experience in physical rehabilitation, restorative mobility, and patient-centered musculoskeletal therapy.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'About the Doctor',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          bioText,
          maxLines: _bioExpanded ? null : 3,
          overflow: _bioExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF475569),
            height: 1.55,
          ),
        ),
        if (bioText.length > 120)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => setState(() => _bioExpanded = !_bioExpanded),
              child: Text(
                _bioExpanded ? 'Show less' : 'Read more',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),

        if (doc.registration != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDFA),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCCFBF1)),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.shieldCheck, color: AppColors.primary, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verified Medical Practitioner',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        '${doc.registration!['council'] ?? 'State Council'} • Reg: ${doc.registration!['number'] ?? 'Verified'}',
                        style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        if (doc.expertise.isNotEmpty) ...[
          Text(
            'Clinical Focus & Expertise',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in (_showAllExpertise || doc.expertise.length <= 5
                  ? doc.expertise
                  : doc.expertise.take(5)))
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    item,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
              if (doc.expertise.length > 5)
                InkWell(
                  onTap: () =>
                      setState(() => _showAllExpertise = !_showAllExpertise),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBF8FA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBAE6FD)),
                    ),
                    child: Text(
                      _showAllExpertise
                          ? 'Show less'
                          : '+${doc.expertise.length - 5} more',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0891B2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],

        _buildHomeVisitCoverage(doc),
        const SizedBox(height: 20),

        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () => setState(() => _selectedTabIndex = 1),
            child: Text(
              'Book Appointment',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 7. TAB 2: REVIEWS
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildTabReviews(DoctorModel doc, AsyncValue<List<ReviewModel>> reviewsAsync) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Patient Reviews',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
              ),
            ),
            Row(
              children: [
                if (doc.rating > 0) ...[
                  const Icon(LucideIcons.star, size: 16, color: Color(0xFFF59E0B)),
                  const SizedBox(width: 4),
                  Text(
                    '${doc.rating.toStringAsFixed(1)} (${doc.reviewCount})',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ] else
                  Text(
                    'New Practitioner',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0891B2),
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        reviewsAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
          error: (e, _) => ErrorView(
            error: e,
            compact: true,
            onRetry: () => ref.invalidate(doctorReviewsProvider(widget.slug)),
          ),
          data: (reviews) {
            if (reviews.isEmpty) {
              return _buildNoReviewsState(doc);
            }
            return Column(
              children: reviews.map((r) => _buildReviewCard(r)).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildNoReviewsState(DoctorModel doc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFFEBF8FA),
              shape: BoxShape.circle,
            ),
            child: const Icon(LucideIcons.messageSquare, size: 24, color: Color(0xFF0891B2)),
          ),
          const SizedBox(height: 12),
          Text(
            'No Reviews Yet',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Reviews will appear after patients complete consultations with ${doc.name}.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(ReviewModel r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                r.patientName,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
              Row(
                children: List.generate(
                  5,
                  (i) => Icon(
                    LucideIcons.star,
                    size: 13,
                    color: i < r.rating.round() ? const Color(0xFFF59E0B) : const Color(0xFFCBD5E1),
                  ),
                ),
              ),
            ],
          ),
          if (r.date != null) ...[
            const SizedBox(height: 2),
            Text(
              r.date!,
              style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF94A3B8)),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            r.comment,
            style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF475569), height: 1.45),
          ),
        ],
      ),
    );
  }
}
