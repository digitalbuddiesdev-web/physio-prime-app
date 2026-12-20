import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/fluid_pressable.dart';
import '../../domain/doctor_model.dart';

/// Shared Doctor portrait widget with consistent `BoxFit.cover` framing,
/// safe finite memory-cache sizing, loading placeholder, and graceful fallback.
class DoctorPortraitImage extends StatelessWidget {
  final String? photo;
  final double width;
  final double height;
  final double borderRadius;

  const DoctorPortraitImage({
    super.key,
    required this.photo,
    this.width = 84,
    this.height = 92,
    this.borderRadius = 18,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE6F7FA), Color(0xFFF0FDFA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: _buildImage(),
      ),
    );
  }

  Widget _buildImage() {
    final p = photo;
    if (p != null && p.isNotEmpty) {
      if (p.startsWith('assets/')) {
        return Image.asset(
          p,
          width: width,
          height: height,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (_, _, _) => _fallback(),
        );
      }
      return CachedNetworkImage(
        imageUrl: p,
        width: width,
        height: height,
        memCacheWidth: width.isFinite ? (width * 2.5).round() : null,
        memCacheHeight: height.isFinite ? (height * 2.5).round() : null,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        placeholder: (_, _) => Container(
          width: width,
          height: height,
          color: const Color(0xFFEAF6F8),
          child: const Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        errorWidget: (_, _, _) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    final iconSize =
        width.isFinite ? (width * 0.42).clamp(24.0, 44.0) : 38.0;
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFEAF6F8),
      child: Center(
        child: Icon(
          LucideIcons.userRound,
          size: iconSize,
          color: const Color(0xFF0891B2),
        ),
      ),
    );
  }
}

/// Unified Doctor Card used across all doctor list screens (`DoctorsScreen`,
/// `CategoryDetailScreen`, `BookingMenuScreen`, and `BookingWizardScreen`)
/// so every doctor list looks and behaves consistently.
class DoctorCard extends StatelessWidget {
  final DoctorModel doctor;
  final VoidCallback? onTap;
  final VoidCallback? onBookTap;
  final num? feeOverride;
  final bool isSelected;
  final EdgeInsetsGeometry margin;
  final String? actionLabel;

  const DoctorCard({
    super.key,
    required this.doctor,
    this.onTap,
    this.onBookTap,
    this.feeOverride,
    this.isSelected = false,
    this.margin = const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    final fee = feeOverride ?? doctor.startingFee;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFF0FDFA) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF0891B2)
              : const Color(0xFFE2E8F0).withValues(alpha: 0.85),
          width: isSelected ? 1.8 : 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C0F172A),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap ??
              () => context.push('/doctor/${doctor.slug}', extra: doctor),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDFA),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFCCFBF1)),
                      ),
                      child: DoctorPortraitImage(
                        photo: doctor.photo,
                        width: 104,
                        height: 114,
                        borderRadius: 18,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  doctor.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (doctor.verified) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: Color(0xFF0891B2),
                                ),
                              ],
                              if (isSelected) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  LucideIcons.circleCheck,
                                  size: 17,
                                  color: Color(0xFF0891B2),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            doctor.specialty,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0E7490),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFFFEF3C7),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 14,
                                      color: Color(0xFFF59E0B),
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      doctor.ratingDisplay,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFD97706),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (doctor.experienceYears > 0) ...[
                                const SizedBox(width: 8),
                                Text(
                                  '${doctor.experienceYears}+ yrs',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 8),
                              Expanded(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      LucideIcons.mapPin,
                                      size: 12,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    const SizedBox(width: 3),
                                    Flexible(
                                      child: Text(
                                        doctor.distanceDisplay,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF64748B),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                Container(height: 1, color: const Color(0xFFF1F5F9)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (fee > 0) ...[
                          Text(
                            '₹${fee.toInt()}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (doctor.homeVisitsEnabled)
                          _ModeDot(
                            icon: LucideIcons.home,
                            label: 'Home',
                          ),
                        if (doctor.homeVisitsEnabled &&
                            doctor.onlineVisitsEnabled)
                          const SizedBox(width: 4),
                        if (doctor.onlineVisitsEnabled)
                          _ModeDot(
                            icon: LucideIcons.video,
                            label: 'Video',
                          ),
                      ],
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: onBookTap ??
                          onTap ??
                          () => context.push(
                                '/doctor/${doctor.slug}',
                                extra: doctor,
                              ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          gradient: (isSelected || onBookTap != null)
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFF0D9488),
                                    Color(0xFF0891B2),
                                  ],
                                )
                              : null,
                          color: (isSelected || onBookTap != null)
                              ? null
                              : const Color(0xFFEBF8FA),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          actionLabel ??
                              (isSelected
                                  ? 'Selected'
                                  : (onBookTap != null
                                      ? 'Book Now'
                                      : 'View & Book')),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: (isSelected || onBookTap != null)
                                ? Colors.white
                                : const Color(0xFF0E7490),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeDot extends StatelessWidget {
  final IconData icon;
  final String label;
  const _ModeDot({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: const Color(0xFF0891B2)),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}

/// Attractive horizontal slider card for [HomeScreen]'s Best Doctors carousel.
class DoctorSliderCard extends StatelessWidget {
  final DoctorModel doctor;
  final VoidCallback? onTap;

  const DoctorSliderCard({
    super.key,
    required this.doctor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fee = doctor.startingFee;

    return SizedBox(
      width: 256,
      child: FluidPressable(
        onTap: onTap ??
            () => context.push('/doctor/${doctor.slug}', extra: doctor),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0E0F172A),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Portrait Header with rating + verified overlay
              Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                    child: DoctorPortraitImage(
                      photo: doctor.photo,
                      width: 234,
                      height: 154,
                      borderRadius: 18,
                    ),
                  ),
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 13.5,
                            color: Color(0xFFF59E0B),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            doctor.ratingDisplay,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (doctor.verified)
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0891B2).withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              size: 11.5,
                              color: Colors.white,
                            ),
                            SizedBox(width: 3),
                            Text(
                              'Verified',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doctor.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            doctor.specialty,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0E7490),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Icon(
                            LucideIcons.award,
                            size: 12,
                            color: Color(0xFF0891B2),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${doctor.experienceYears > 0 ? doctor.experienceYears : 5}+ yrs',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            LucideIcons.mapPin,
                            size: 12,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              doctor.distanceDisplay,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            fee > 0 ? '₹${fee.toInt()}' : 'Book Visit',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF0D9488), Color(0xFF0891B2)],
                              ),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Text(
                              'Book',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
