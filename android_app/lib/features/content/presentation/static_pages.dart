import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../data/content_repository.dart';

final aboutCmsProvider = FutureProvider<Map<String, dynamic>?>((ref) {
  return ref.read(contentRepositoryProvider).getCmsPage('about');
});

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cmsAsync = ref.watch(aboutCmsProvider);
    final cmsData = cmsAsync.valueOrNull;
    final dynamicTitle = cmsData?['heroTitle']?.toString() ?? cmsData?['title']?.toString();
    final dynamicSubtitle = cmsData?['heroSubtitle']?.toString() ?? cmsData?['mission']?.toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('About PhysioPrime'),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(dynamicTitle ?? 'Our Mission', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 10),
            Text(
              dynamicSubtitle ??
                  'PhysioPrime was founded to make high-standard, accredited physiotherapy care accessible directly at patients\' doorsteps and via secure, low-latency teleconsultations.',
              style: const TextStyle(fontSize: 14, color: AppColors.bodyText, height: 1.55),
            ),
            const SizedBox(height: 20),
            Text('Clinical Quality Standards', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            const Text(
              'Every clinician on the PhysioPrime network is verified against their State Council of Occupational & Physiotherapy (OTPT) registration. We follow evidence-based recovery protocols and use sanitized, portable electrotherapy and mobility equipment.',
              style: TextStyle(fontSize: 14, color: AppColors.bodyText, height: 1.55),
            ),
            const SizedBox(height: 24),
            Text('Frequently Asked Questions', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            const _FaqAccordionTile(
              question: 'Are all PhysioPrime doctors council-registered?',
              answer:
                  'Yes. Every physiotherapist undergoes mandatory OTPT state council verification, degree validation, and clinical protocol review prior to taking appointments.',
            ),
            const _FaqAccordionTile(
              question: 'Which cities do you currently serve?',
              answer:
                  'Doorstep home visits are active across Nagpur and select Maharashtra metros, while HD Video Teleconsultations are available pan-India.',
            ),
          ],
        ),
      ),
    );
  }
}

class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('How It Works'),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _StepTile(
            step: '1',
            title: 'Choose Mode & Specialist',
            desc: 'Select between Home Visit or HD Video Consult. Filter doctors by orthopedic, neuro, or sports specializations.',
          ),
          const _StepTile(
            step: '2',
            title: 'Select Date & Capacity Slot',
            desc: 'Pick your preferred date and real-time slot window. All times are synchronized live with doctor availability.',
          ),
          const _StepTile(
            step: '3',
            title: 'Consultation & Assessment',
            desc: 'The physiotherapist visits your home with clinical equipment or connects over video to perform musculoskeletal assessment.',
          ),
          const _StepTile(
            step: '4',
            title: 'Digital Prescription & Exercises',
            desc: 'Receive personalized exercise regimens and precautions directly in your Patient Dashboard.',
          ),
          const SizedBox(height: 12),
          Text('Common Questions', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          const _FaqAccordionTile(
            question: 'What equipment does the physiotherapist bring for a home visit?',
            answer:
                'Your physiotherapist brings portable electrotherapy modalities (IFT, TENS, Ultrasound), resistance bands, goniometers, and sanitization supplies as clinically indicated.',
          ),
          const _FaqAccordionTile(
            question: 'Can I reschedule or cancel my appointment?',
            answer:
                'Yes. You can reschedule or cancel upcoming sessions directly from My Appointments in the app.',
          ),
          const _FaqAccordionTile(
            question: 'How do I join an Online Video Consultation?',
            answer:
                'Open your confirmed appointment in My Appointments 5 minutes before the scheduled window and tap "Join Video Consultation".',
          ),
        ],
      ),
    );
  }
}

class PricingScreen extends StatelessWidget {
  const PricingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pricing & Plans'),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Home Visit Session', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  const Text(
                    '₹799 - ₹1,200 / session',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '• 45-60 minute personalized 1-on-1 session\n• Portable electrotherapy, IFT/TENS & manual therapy included\n• Zero travel hassle for elderly or post-op patients',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('HD Video Teleconsultation', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  const Text(
                    '₹499 - ₹699 / session',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.accentTeal),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '• 30-45 minute live video assessment\n• Postural correction & guided home exercises\n• Digital prescription delivered to app',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Billing & Payment FAQs', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          const _FaqAccordionTile(
            question: 'Can I pay after the consultation?',
            answer:
                'For Home Visits, you can choose either "Pay Now Online" (UPI / Card / NetBanking via Razorpay) or "Pay at Visit". Online Video Consultations require prepayment to activate the live video room.',
          ),
          const _FaqAccordionTile(
            question: 'Are multi-session recovery packages available?',
            answer:
                'Yes. After your initial assessment, your physiotherapist can recommend a customized 5, 10, or 15-session rehabilitation plan tailored to your recovery goals.',
          ),
        ],
      ),
    );
  }
}

class _FaqAccordionTile extends StatelessWidget {
  final String question;
  final String answer;

  const _FaqAccordionTile({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          title: Text(
            question,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.headingText),
          ),
          children: [
            Text(
              answer,
              style: const TextStyle(fontSize: 13, color: AppColors.bodyText, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final String step;
  final String title;
  final String desc;

  const _StepTile({required this.step, required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary,
            child: Text(step, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(desc, style: const TextStyle(color: AppColors.bodyText, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
