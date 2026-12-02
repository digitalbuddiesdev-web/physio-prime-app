import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../data/doctor_repository.dart';
import '../domain/doctor_models.dart';
import '../providers/doctor_portal_providers.dart';

class DoctorFinanceScreen extends ConsumerStatefulWidget {
  const DoctorFinanceScreen({super.key});

  @override
  ConsumerState<DoctorFinanceScreen> createState() =>
      _DoctorFinanceScreenState();
}

class _DoctorFinanceScreenState extends ConsumerState<DoctorFinanceScreen> {
  int _tabIndex = 0; // 0 = Earnings, 1 = Payments, 2 = Payouts

  Future<void> _showRequestPayoutSheet(DoctorPayoutSummary summary) async {
    final rupeesCtrl = TextEditingController(
      text: summary.availableBalancePaise > 0
          ? '${(summary.availableBalancePaise / 100).floor()}'
          : '',
    );
    String method = 'upi';
    bool submitting = false;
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
                    'Request Payout Settlement',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Available Balance: ${Money.fromPaise(summary.availableBalancePaise)}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0D9488),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: rupeesCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Withdrawal Amount (₹)',
                      prefixIcon:
                          const Icon(LucideIcons.indianRupee, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('UPI Transfer'),
                          selected: method == 'upi',
                          onSelected: (_) =>
                              setSheetState(() => method = 'upi'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Bank NEFT/IMPS'),
                          selected: method == 'bank_transfer',
                          onSelected: (_) =>
                              setSheetState(() => method = 'bank_transfer'),
                        ),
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
                    onPressed: submitting
                        ? null
                        : () async {
                            final rupees =
                                int.tryParse(rupeesCtrl.text.trim()) ?? 0;
                            final paise = rupees * 100;
                            if (paise <= 0 ||
                                paise > summary.availableBalancePaise) {
                              setSheetState(() {
                                sheetError =
                                    'Enter a valid amount up to your available balance.';
                              });
                              return;
                            }
                            setSheetState(() {
                              submitting = true;
                              sheetError = null;
                            });
                            try {
                              await ref
                                  .read(doctorRepositoryProvider)
                                  .requestPayout(
                                    amountPaise: paise,
                                    paymentMethod: method,
                                  );
                              ref.invalidate(doctorPayoutSummaryProvider);
                              ref.invalidate(doctorPayoutsListProvider);
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Payout request submitted to PhysioPrime Finance!',
                                    ),
                                    backgroundColor: Color(0xFF0D9488),
                                  ),
                                );
                              }
                            } catch (e) {
                              setSheetState(() {
                                sheetError = ApiException.from(e).message;
                                submitting = false;
                              });
                            }
                          },
                    child: const Text('Submit Payout Request'),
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
    final earningsAsync = ref.watch(doctorEarningsSummaryProvider);
    final paymentsAsync = ref.watch(doctorPaymentsProvider);
    final payoutSumAsync = ref.watch(doctorPayoutSummaryProvider);
    final payoutsListAsync = ref.watch(doctorPayoutsListProvider);
    final period = ref.watch(doctorEarningsPeriodProvider);
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: const FrostedGlassAppBar(
        title: Text('Earnings & Payouts'),
      ),
      body: RefreshIndicator(
        color: const Color(0xFF0891B2),
        onRefresh: () async {
          ref.invalidate(doctorEarningsSummaryProvider);
          ref.invalidate(doctorPaymentsProvider);
          ref.invalidate(doctorPayoutSummaryProvider);
          ref.invalidate(doctorPayoutsListProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(20, topPadding + 12, 20, 120),
          children: [
            // Segmented Tabs
            Container(
              height: 44,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  for (final (idx, label) in [
                    (0, 'Earnings'),
                    (1, 'Payments'),
                    (2, 'Payouts'),
                  ])
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _tabIndex = idx),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _tabIndex == idx
                                ? Colors.white
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: _tabIndex == idx
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (_tabIndex == 0) ...[
              // Period selector
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (final (pKey, pLabel) in [
                    ('week', '7 Days'),
                    ('month', '30 Days'),
                    ('year', '1 Year'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text(pLabel),
                        selected: period == pKey,
                        onSelected: (_) => ref
                            .read(doctorEarningsPeriodProvider.notifier)
                            .state = pKey,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              earningsAsync.when(
                data: (s) => Column(
                  children: [
                    _FinanceSummaryCard(
                      title: 'Net Paid Earnings',
                      amount: Money.fromPaise(s.paidEarningsPaise),
                      subtitle:
                          '${s.completedCount} completed sessions (${s.percentChange >= 0 ? '+' : ''}${s.percentChange}% vs previous period)',
                      color: const Color(0xFF0D9488),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _FinanceSummaryCard(
                            title: 'Pending Settlement',
                            amount: Money.fromPaise(s.pendingEarningsPaise),
                            subtitle: 'Upcoming post-pay',
                            color: const Color(0xFFD97706),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _FinanceSummaryCard(
                            title: 'Total Gross/Net',
                            amount: Money.fromPaise(s.totalEarningsPaise),
                            subtitle: '${s.appointmentCount} total bookings',
                            color: const Color(0xFF0284C7),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text(e.toString()),
              ),
            ] else if (_tabIndex == 1) ...[
              paymentsAsync.when(
                data: (payments) {
                  if (payments.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'No payment transactions recorded yet.',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final p in payments)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFF1F5F9)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.patientName,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '${p.bookingId} · ${p.date} · ${p.mode.toUpperCase()}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    Money.fromPaise(p.feePaise),
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0891B2),
                                    ),
                                  ),
                                  Text(
                                    p.paymentStatus.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: p.paymentStatus == 'paid'
                                          ? const Color(0xFF15803D)
                                          : const Color(0xFFD97706),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text(e.toString()),
              ),
            ] else ...[
              payoutSumAsync.when(
                data: (sum) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _FinanceSummaryCard(
                      title: 'Available for Withdrawal',
                      amount: Money.fromPaise(sum.availableBalancePaise),
                      subtitle:
                          'Total Paid Out: ${Money.fromPaise(sum.totalPaidPaise)} · Pending: ${Money.fromPaise(sum.pendingPayoutPaise)}',
                      color: const Color(0xFF0891B2),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D9488),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: sum.availableBalancePaise > 0
                          ? () => _showRequestPayoutSheet(sum)
                          : null,
                      icon: const Icon(LucideIcons.banknote, size: 18),
                      label: const Text(
                        'Request Payout Withdrawal',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text(e.toString()),
              ),
              const SizedBox(height: 18),
              const Text(
                'Payout History',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),
              payoutsListAsync.when(
                data: (list) {
                  if (list.isEmpty) {
                    return const Text(
                      'No payout requests submitted yet.',
                      style: TextStyle(color: Color(0xFF64748B)),
                    );
                  }
                  return Column(
                    children: [
                      for (final item in list)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFF1F5F9)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    Money.fromPaise(item.amountPaise),
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Method: ${(item.paymentMethod ?? 'UPI').toUpperCase()}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: item.status == 'completed'
                                      ? const Color(0xFFDCFCE7)
                                      : const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  item.status.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: item.status == 'completed'
                                        ? const Color(0xFF15803D)
                                        : const Color(0xFFD97706),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (e, _) => Text(e.toString()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FinanceSummaryCard extends StatelessWidget {
  final String title;
  final String amount;
  final String subtitle;
  final Color color;

  const _FinanceSummaryCard({
    required this.title,
    required this.amount,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            amount,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11.5,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
