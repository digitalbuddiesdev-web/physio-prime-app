import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../data/doctor_repository.dart';
import '../domain/doctor_models.dart';
import '../providers/doctor_portal_providers.dart';

class DoctorAppointmentDetailScreen extends ConsumerStatefulWidget {
  final String bookingId;
  final DoctorAppointmentModel? initial;
  final bool openPrescription;

  const DoctorAppointmentDetailScreen({
    super.key,
    required this.bookingId,
    this.initial,
    this.openPrescription = false,
  });

  @override
  ConsumerState<DoctorAppointmentDetailScreen> createState() =>
      _DoctorAppointmentDetailScreenState();
}

class _DoctorAppointmentDetailScreenState
    extends ConsumerState<DoctorAppointmentDetailScreen> {
  DoctorAppointmentModel? _appointment;
  DoctorPrescriptionModel? _prescription;
  bool _loading = true;
  bool _busy = false;
  bool _didAutoOpenPrescription = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _appointment = widget.initial;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref
          .read(doctorRepositoryProvider)
          .getAppointmentDetail(widget.bookingId);
      if (!mounted) return;
      setState(() {
        _appointment = res.appointment;
        _prescription = res.prescription;
        _loading = false;
      });
      if (widget.openPrescription &&
          !_didAutoOpenPrescription &&
          res.appointment.isCompleted &&
          res.prescription == null) {
        _didAutoOpenPrescription = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showWritePrescriptionSheet();
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiException.from(e).message;
        _loading = false;
      });
    }
  }

  void _invalidateLists() {
    ref.invalidate(doctorAppointmentsProvider);
    ref.invalidate(todayDoctorAppointmentsProvider);
    ref.invalidate(doctorEarningsSummaryProvider);
    ref.invalidate(doctorPayoutSummaryProvider);
    ref.invalidate(doctorPatientsProvider);
  }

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

  // ---------------------------------------------------------------------------
  // 1. Start / Complete Session (with Post-Pay WhatsApp/SMS OTP support)
  // ---------------------------------------------------------------------------

  Future<void> _handleSessionAction({required bool isStart}) async {
    final apt = _appointment;
    if (apt == null || _busy) return;

    if (!apt.isPostpay) {
      // Pre-paid session: start or complete immediately
      setState(() => _busy = true);
      try {
        final updated = isStart
            ? await ref
                .read(doctorRepositoryProvider)
                .startSession(apt.bookingId)
            : await ref
                .read(doctorRepositoryProvider)
                .completeSession(apt.bookingId);
        setState(() => _appointment = updated);
        _invalidateLists();
        _showSnack(
          isStart
              ? 'Session started!'
              : 'Session completed! You can now write a digital prescription.',
        );
      } catch (e) {
        _showSnack(ApiException.from(e).message, error: true);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    // Post-pay session: requires 6-digit patient OTP
    await _showOtpSessionSheet(apt: apt, isStart: isStart);
  }

  Future<void> _showOtpSessionSheet({
    required DoctorAppointmentModel apt,
    required bool isStart,
  }) async {
    final otpCtrl = TextEditingController();
    bool sendingOtp = false;
    bool verifyingOtp = false;
    bool otpSent = false;
    String? sheetError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
            return Container(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + bottomInset),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  Text(
                    isStart
                        ? 'Start Post-Pay Session (OTP)'
                        : 'Complete Post-Pay Session (OTP)',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isStart
                        ? 'Send a 6-digit start OTP to ${apt.patientName} on WhatsApp/SMS and enter it below to begin the session.'
                        : 'Enter the 6-digit completion OTP sent to ${apt.patientName} to mark the session completed.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: sendingOtp
                        ? null
                        : () async {
                            setSheetState(() {
                              sendingOtp = true;
                              sheetError = null;
                            });
                            try {
                              await ref
                                  .read(doctorRepositoryProvider)
                                  .sendSessionOtp(apt.bookingId);
                              setSheetState(() {
                                otpSent = true;
                                sendingOtp = false;
                              });
                            } catch (e) {
                              setSheetState(() {
                                sheetError = ApiException.from(e).message;
                                sendingOtp = false;
                              });
                            }
                          },
                    icon: sendingOtp
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.send, size: 15),
                    label: Text(
                      otpSent
                          ? 'Resend 6-Digit OTP to Patient'
                          : 'Send 6-Digit OTP to Patient',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: otpCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    decoration: InputDecoration(
                      labelText: '6-Digit Patient OTP',
                      hintText: '123456',
                      prefixIcon: const Icon(LucideIcons.keyRound, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  if (sheetError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      sheetError!,
                      style: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0891B2),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: verifyingOtp
                          ? null
                          : () async {
                              final code = otpCtrl.text.trim();
                              if (code.length != 6) {
                                setSheetState(() {
                                  sheetError =
                                      'Please enter the 6-digit OTP code.';
                                });
                                return;
                              }
                              setSheetState(() {
                                verifyingOtp = true;
                                sheetError = null;
                              });
                              try {
                                final updated = isStart
                                    ? await ref
                                        .read(doctorRepositoryProvider)
                                        .startSession(apt.bookingId, otp: code)
                                    : await ref
                                        .read(doctorRepositoryProvider)
                                        .completeSession(
                                          apt.bookingId,
                                          otp: code,
                                        );
                                if (mounted) {
                                  setState(() => _appointment = updated);
                                }
                                _invalidateLists();
                                if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                                _showSnack(
                                  isStart
                                      ? 'OTP verified! Session started.'
                                      : 'OTP verified! Session completed.',
                                );
                              } catch (e) {
                                setSheetState(() {
                                  sheetError = ApiException.from(e).message;
                                  verifyingOtp = false;
                                });
                              }
                            },
                      child: verifyingOtp
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isStart
                                  ? 'Verify OTP & Start Session'
                                  : 'Verify OTP & Complete Session',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Post-Pay Collection: Cash Collection & Razorpay UPI QR
  // ---------------------------------------------------------------------------

  Future<void> _handleCollectCash() async {
    final apt = _appointment;
    if (apt == null || _busy) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Cash Collection'),
        content: Text(
          'Confirm that you have collected ${Money.fromPaise(apt.feePaise)} in cash from ${apt.patientName}? This will mark the appointment paid and record the entry in your cash ledger.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0D9488),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Cash Received'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _busy = true);
    try {
      final updated = await ref
          .read(doctorRepositoryProvider)
          .collectCash(apt.bookingId);
      setState(() => _appointment = updated);
      _invalidateLists();
      _showSnack('Cash payment recorded in ledger!');
    } catch (e) {
      _showSnack(ApiException.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleGenerateUpiQr() async {
    final apt = _appointment;
    if (apt == null || _busy) return;

    setState(() => _busy = true);
    Map<String, dynamic>? qr;
    try {
      qr = await ref
          .read(doctorRepositoryProvider)
          .generateUpiQr(apt.bookingId);
    } catch (e) {
      _showSnack(ApiException.from(e).message, error: true);
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);

    final imageUrl = qr['imageUrl']?.toString() ?? qr['image_url']?.toString();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Scan to Pay via UPI',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${apt.patientName} · ${Money.fromPaise(apt.feePaise)}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0891B2),
              ),
            ),
            const SizedBox(height: 16),
            if (imageUrl != null && imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  width: 220,
                  height: 220,
                  fit: BoxFit.contain,
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text('QR ID: ${qr?['id'] ?? 'Generated'}'),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _loadDetail();
                },
                child: const Text('Done / Refresh Status'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Reschedule Appointment Modal
  // ---------------------------------------------------------------------------

  Future<void> _showRescheduleSheet() async {
    final apt = _appointment;
    if (apt == null) return;

    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    List<DoctorSlotWindow> windows = [];
    DoctorSlotWindow? chosenWindow;
    bool loadingWindows = true;
    bool submitting = false;
    String? sheetError;

    String fmtDate(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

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
            Future<void> loadForDate(DateTime d) async {
              setSheetState(() {
                loadingWindows = true;
                sheetError = null;
                chosenWindow = null;
              });
              try {
                final list = await ref
                    .read(doctorRepositoryProvider)
                    .getAvailableWindows(fmtDate(d));
                setSheetState(() {
                  windows = list.where((w) => w.hasFreeSlot).toList();
                  if (windows.isNotEmpty) chosenWindow = windows.first;
                  loadingWindows = false;
                });
              } catch (e) {
                setSheetState(() {
                  sheetError = ApiException.from(e).message;
                  loadingWindows = false;
                });
              }
            }

            if (loadingWindows && windows.isEmpty && sheetError == null) {
              Future.microtask(() => loadForDate(selectedDate));
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                28 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Reschedule Appointment',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 60)),
                      );
                      if (picked != null) {
                        selectedDate = picked;
                        await loadForDate(picked);
                      }
                    },
                    icon: const Icon(LucideIcons.calendar, size: 16),
                    label: Text('New Date: ${fmtDate(selectedDate)}'),
                  ),
                  const SizedBox(height: 14),
                  if (loadingWindows)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (windows.isEmpty)
                    const Text(
                      'No free schedule windows on this date. Try another date.',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final w in windows)
                          ChoiceChip(
                            label: Text('${w.start} - ${w.end}'),
                            selected: chosenWindow == w,
                            onSelected: (_) =>
                                setSheetState(() => chosenWindow = w),
                          ),
                      ],
                    ),
                  if (sheetError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      sheetError!,
                      style: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0891B2),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: (submitting || chosenWindow == null)
                        ? null
                        : () async {
                            setSheetState(() {
                              submitting = true;
                              sheetError = null;
                            });
                            try {
                              await ref
                                  .read(doctorRepositoryProvider)
                                  .rescheduleAppointment(
                                    bookingId: apt.bookingId,
                                    date: fmtDate(selectedDate),
                                    windowStart: chosenWindow!.start,
                                    windowEnd: chosenWindow!.end,
                                  );
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                              _invalidateLists();
                              await _loadDetail();
                              _showSnack('Appointment rescheduled!');
                            } catch (e) {
                              setSheetState(() {
                                sheetError = ApiException.from(e).message;
                                submitting = false;
                              });
                            }
                          },
                    child: const Text('Confirm Reschedule'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Write Digital Prescription Sheet (`POST /doctor/appointments/:id/prescription`)
  // ---------------------------------------------------------------------------

  Future<void> _showWritePrescriptionSheet() async {
    final apt = _appointment;
    if (apt == null) return;

    final diagnosisCtrl = TextEditingController();
    final adviceCtrl = TextEditingController();
    final followUpDateCtrl = TextEditingController();
    final List<(TextEditingController, TextEditingController, TextEditingController, TextEditingController)> medControllers = [
      (
        TextEditingController(),
        TextEditingController(),
        TextEditingController(),
        TextEditingController(),
      ),
    ];
    bool saving = false;
    String? sheetError;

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
                  16,
                  20,
                  28 + MediaQuery.of(ctx).viewInsets.bottom,
                ),
                children: [
                  const Text(
                    'Write Digital Prescription & EHR',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Patient: ${apt.patientName} (${apt.bookingId})',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: diagnosisCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Clinical Diagnosis / Assessment',
                      hintText: 'e.g. Lumbar Radiculopathy (L4-L5)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Exercises / Medications',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          setSheetState(() {
                            medControllers.add((
                              TextEditingController(),
                              TextEditingController(),
                              TextEditingController(),
                              TextEditingController(),
                            ));
                          });
                        },
                        icon: const Icon(LucideIcons.plus, size: 15),
                        label: const Text('Add Item'),
                      ),
                    ],
                  ),
                  for (var i = 0; i < medControllers.length; i++)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          TextField(
                            controller: medControllers[i].$1,
                            decoration: InputDecoration(
                              labelText: 'Exercise / Medicine #${i + 1} Name *',
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: medControllers[i].$2,
                                  decoration: const InputDecoration(
                                    labelText: 'Sets / Dosage',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: medControllers[i].$3,
                                  decoration: const InputDecoration(
                                    labelText: 'Frequency',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: medControllers[i].$4,
                                  decoration: const InputDecoration(
                                    labelText: 'Duration',
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: adviceCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Rehab & Posture Advice / Notes',
                      hintText: 'Ergonomic instructions, ice/heat therapy...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: followUpDateCtrl,
                    readOnly: true,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate:
                            DateTime.now().add(const Duration(days: 7)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 180)),
                      );
                      if (picked != null) {
                        followUpDateCtrl.text =
                            '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Recommended Follow-Up Date (Optional)',
                      hintText: 'YYYY-MM-DD',
                      prefixIcon: const Icon(LucideIcons.calendar, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  if (sheetError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      sheetError!,
                      style: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0891B2),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: saving
                          ? null
                          : () async {
                              final items = medControllers
                                  .where((c) => c.$1.text.trim().isNotEmpty)
                                  .map(
                                    (c) => DoctorMedicineItem(
                                      name: c.$1.text.trim(),
                                      dosage: c.$2.text.trim(),
                                      frequency: c.$3.text.trim(),
                                      duration: c.$4.text.trim(),
                                    ),
                                  )
                                  .toList();

                              setSheetState(() {
                                saving = true;
                                sheetError = null;
                              });
                              try {
                                final saved = await ref
                                    .read(doctorRepositoryProvider)
                                    .createPrescription(
                                      bookingId: apt.bookingId,
                                      diagnosis: diagnosisCtrl.text,
                                      medicines: items,
                                      advice: adviceCtrl.text,
                                      followUpDate: followUpDateCtrl.text,
                                    );
                                if (mounted) {
                                  setState(() => _prescription = saved);
                                }
                                if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                                _showSnack('Digital prescription issued!');
                              } catch (e) {
                                setSheetState(() {
                                  sheetError = ApiException.from(e).message;
                                  saving = false;
                                });
                              }
                            },
                      child: saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Issue Prescription',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF475569),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: saving
                          ? null
                          : () {
                              Navigator.pop(sheetCtx);
                              _showSnack(
                                'Prescription skipped for now. You can write it anytime from this appointment.',
                              );
                            },
                      child: const Text(
                        'Skip for now',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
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
    final apt = _appointment;
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: FrostedGlassAppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/appointments'),
        ),
        title: Text(apt?.bookingId ?? 'Appointment Detail'),
      ),
      body: _loading && apt == null
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF0891B2)),
            )
          : apt == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error ?? 'Appointment could not be loaded.'),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _loadDetail,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: const Color(0xFF0891B2),
                  onRefresh: _loadDetail,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(20, topPadding + 12, 20, 40),
                    children: [
                      // 1. Patient & Booking Summary Card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFF1F5F9)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    apt.patientName,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                Text(
                                  Money.fromPaise(apt.feePaise),
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0891B2),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _DetailPill(
                                  icon: apt.isOnline
                                      ? LucideIcons.video
                                      : LucideIcons.home,
                                  label: apt.isOnline
                                      ? 'Online Video'
                                      : 'Home Visit',
                                  color: const Color(0xFF0284C7),
                                ),
                                _DetailPill(
                                  icon: LucideIcons.wallet,
                                  label:
                                      '${apt.paymentMode.toUpperCase()} · ${apt.paymentStatus.toUpperCase()}',
                                  color: apt.isPaid
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFFD97706),
                                ),
                                _DetailPill(
                                  icon: LucideIcons.activity,
                                  label: apt.isSessionStarted && apt.isUpcoming
                                      ? 'IN SESSION'
                                      : apt.status.toUpperCase(),
                                  color: const Color(0xFF0D9488),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            _InfoRow(
                              icon: LucideIcons.calendar,
                              label: 'Date & Slot',
                              value: '${apt.date} · ${apt.timeSlot}',
                            ),
                            if (apt.patientPhone != null &&
                                apt.patientPhone!.isNotEmpty)
                              _InfoRow(
                                icon: LucideIcons.phone,
                                label: 'Patient Mobile',
                                value: apt.patientPhone!,
                                trailing: IconButton(
                                  icon: const Icon(
                                    LucideIcons.phoneCall,
                                    size: 18,
                                    color: Color(0xFF0891B2),
                                  ),
                                  onPressed: () {
                                    launchUrl(
                                      Uri.parse('tel:${apt.patientPhone}'),
                                    );
                                  },
                                ),
                              ),
                            if ((apt.symptom != null &&
                                    apt.symptom!.trim().isNotEmpty) ||
                                apt.formattedAddress.isNotEmpty)
                              Theme(
                                data: Theme.of(context)
                                    .copyWith(dividerColor: Colors.transparent),
                                child: ExpansionTile(
                                  tilePadding: EdgeInsets.zero,
                                  childrenPadding:
                                      const EdgeInsets.only(top: 4),
                                  title: const Text(
                                    'Concern & visit address',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0891B2),
                                    ),
                                  ),
                                  children: [
                                    if (apt.symptom != null &&
                                        apt.symptom!.trim().isNotEmpty)
                                      _InfoRow(
                                        icon: LucideIcons.clipboardList,
                                        label: 'Health Concern',
                                        value: apt.symptom!,
                                      ),
                                    if (apt.formattedAddress.isNotEmpty)
                                      _InfoRow(
                                        icon: LucideIcons.mapPin,
                                        label: 'Visit Address',
                                        value: apt.formattedAddress,
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 2. Clinical Session & Telehealth Actions (Upcoming)
                      if (apt.isUpcoming) ...[
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: const Color(0xFFF1F5F9)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Clinical Session Controls',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Online Video Join Button
                              if (apt.isOnline) ...[
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0D9488),
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: () => context.push(
                                    '/video-call/${Uri.encodeComponent(apt.bookingId)}',
                                    extra: apt.patientName,
                                  ),
                                  icon: const Icon(LucideIcons.video, size: 18),
                                  label: const Text(
                                    'Launch JaaS Video Consultation',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],

                              // Start or Complete Session Button
                              if (!apt.isSessionStarted)
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0891B2),
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: _busy
                                      ? null
                                      : () =>
                                          _handleSessionAction(isStart: true),
                                  icon: const Icon(LucideIcons.play, size: 18),
                                  label: Text(
                                    apt.isPostpay
                                        ? 'Start Session (Verify Patient OTP)'
                                        : 'Start Clinical Session',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                )
                              else
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF15803D),
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: _busy
                                      ? null
                                      : () =>
                                          _handleSessionAction(isStart: false),
                                  icon: const Icon(
                                    LucideIcons.checkCircle2,
                                    size: 18,
                                  ),
                                  label: Text(
                                    apt.isPostpay
                                        ? 'Complete Session (Verify End OTP)'
                                        : 'Complete Session',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),

                              // Post-Pay Collection Buttons (UPI QR & Cash)
                              if (apt.isPostpay && !apt.isPaid) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: _busy
                                            ? null
                                            : _handleGenerateUpiQr,
                                        icon: const Icon(
                                          LucideIcons.qrCode,
                                          size: 16,
                                        ),
                                        label: const Text('UPI QR Code'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed:
                                            _busy ? null : _handleCollectCash,
                                        icon: const Icon(
                                          LucideIcons.banknote,
                                          size: 16,
                                        ),
                                        label: const Text('Collect Cash'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],

                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed:
                                          _busy ? null : _showRescheduleSheet,
                                      icon: const Icon(
                                        LucideIcons.calendarClock,
                                        size: 16,
                                      ),
                                      label: const Text('Reschedule'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            const Color(0xFFDC2626),
                                      ),
                                      onPressed: _busy
                                          ? null
                                          : () async {
                                              setState(() => _busy = true);
                                              try {
                                                final upd = await ref
                                                    .read(
                                                      doctorRepositoryProvider,
                                                    )
                                                    .updateAppointmentStatus(
                                                      apt.bookingId,
                                                      'no_show',
                                                    );
                                                setState(
                                                  () => _appointment = upd,
                                                );
                                                _invalidateLists();
                                                _showSnack(
                                                  'Marked as No-Show.',
                                                );
                                              } catch (e) {
                                                _showSnack(
                                                  ApiException.from(e).message,
                                                  error: true,
                                                );
                                              } finally {
                                                if (mounted) {
                                                  setState(() => _busy = false);
                                                }
                                              }
                                            },
                                      icon: const Icon(
                                        LucideIcons.userX,
                                        size: 16,
                                      ),
                                      label: const Text('Mark No-Show'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Appointment-Scoped Chat Button
                      if (!apt.isCancelled) ...[
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0891B2),
                            side: const BorderSide(color: Color(0xFF0891B2)),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => context.push(
                            '/appointment/${Uri.encodeComponent(apt.bookingId)}/chat',
                            extra: apt,
                          ),
                          icon: const Icon(LucideIcons.messageSquare, size: 18),
                          label: const Text(
                            'Chat with Patient',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // 3. Prescription & EHR Section (Completed Appointments)
                      if (apt.isCompleted)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: const Color(0xFFF1F5F9)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Digital Prescription & Rehabilitation Plan',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (_prescription == null)
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0891B2),
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: _showWritePrescriptionSheet,
                                  icon: const Icon(
                                    LucideIcons.filePlus2,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Write Digital Prescription',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                )
                              else ...[
                                if (_prescription!.diagnosis != null)
                                  Text(
                                    'Diagnosis: ${_prescription!.diagnosis}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                const SizedBox(height: 8),
                                for (final m in _prescription!.medicines)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Text(
                                      '• ${m.name} (${[m.dosage, m.frequency, m.duration].where((s) => s.isNotEmpty).join(' · ')})',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF334155),
                                      ),
                                    ),
                                  ),
                                if (_prescription!.advice != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Advice: ${_prescription!.advice}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class _DetailPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _DetailPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF0891B2)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF0F172A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
