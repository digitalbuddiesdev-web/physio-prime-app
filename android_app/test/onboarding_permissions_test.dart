import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:physio_prime_app/core/services/onboarding_service.dart';
import 'package:physio_prime_app/core/services/push_notification_service.dart';
import 'package:physio_prime_app/core/widgets/coach_mark_overlay.dart';
import 'package:physio_prime_app/features/dashboard/domain/notification_model.dart';
import 'package:physio_prime_app/features/onboarding/presentation/permissions_screen.dart';

void main() {
  group('OnboardingService Unit Tests', () {
    test('Default onboarding states are false', () async {
      final service = OnboardingService();
      expect(await service.hasCompletedPermissions(), isFalse);
      expect(await service.hasCompletedCoachMarks(), isFalse);
    });

    test('Setting permissions completed persists in memory cache', () async {
      final service = OnboardingService();
      await service.setPermissionsCompleted(true);
      expect(await service.hasCompletedPermissions(), isTrue);
      expect(await service.hasCompletedCoachMarks(), isFalse);
    });

    test('Setting coach marks completed persists in memory cache', () async {
      final service = OnboardingService();
      await service.setCoachMarksCompleted(true);
      expect(await service.hasCompletedCoachMarks(), isTrue);
    });

    test('Resetting coach marks resets only coach marks flag', () async {
      final service = OnboardingService();
      await service.setPermissionsCompleted(true);
      await service.setCoachMarksCompleted(true);

      await service.resetCoachMarks();
      expect(await service.hasCompletedCoachMarks(), isFalse);
      expect(await service.hasCompletedPermissions(), isTrue);
    });

    test('ResetAll clears both permissions and coach marks', () async {
      final service = OnboardingService();
      await service.setPermissionsCompleted(true);
      await service.setCoachMarksCompleted(true);

      await service.resetAll();
      expect(await service.hasCompletedPermissions(), isFalse);
      expect(await service.hasCompletedCoachMarks(), isFalse);
    });
  });

  group('PermissionsScreen UI Tests', () {
    testWidgets('Renders all 4 clinical permission cards and action buttons',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: PermissionsScreen(
              initialStatuses: {
                Permission.locationWhenInUse: PermissionStatus.denied,
                Permission.camera: PermissionStatus.denied,
                Permission.microphone: PermissionStatus.denied,
                Permission.notification: PermissionStatus.denied,
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Header & Shield Badge
      expect(find.text('Permissions for Your Care'), findsOneWidget);
      expect(find.byIcon(LucideIcons.shieldCheck), findsOneWidget);

      // Verify All 4 Permission Cards
      expect(find.text('Location Access'), findsOneWidget);
      expect(find.text('Camera Access'), findsOneWidget);
      expect(find.text('Microphone Access'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);

      // Verify Action Buttons
      expect(find.text('Skip for now'), findsOneWidget);
      expect(find.text('Grant Permissions & Continue'), findsOneWidget);
    });
  });

  group('CoachMarksController & Overlay Widget Tests', () {
    testWidgets('Spotlight overlay displays steps, navigates next, back, and dismisses',
        (tester) async {
      final key1 = GlobalKey();
      final key2 = GlobalKey();
      bool completed = false;
      bool skipped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                Container(
                  key: key1,
                  height: 50,
                  width: 200,
                  color: Colors.blue,
                  child: const Text('Target 1'),
                ),
                const SizedBox(height: 100),
                Container(
                  key: key2,
                  height: 50,
                  width: 200,
                  color: Colors.green,
                  child: const Text('Target 2'),
                ),
              ],
            ),
          ),
        ),
      );

      final BuildContext context = tester.element(find.byType(Scaffold));

      // Show Coach Marks with 2 steps
      CoachMarksController.show(
        context: context,
        steps: [
          CoachMarkStep(
            targetKey: key1,
            title: 'Welcome to Step 1',
            description: 'This is the first spotlight feature.',
            icon: LucideIcons.mapPin,
          ),
          CoachMarkStep(
            targetKey: key2,
            title: 'Welcome to Step 2',
            description: 'This is the second spotlight feature.',
            icon: LucideIcons.search,
          ),
        ],
        onComplete: () => completed = true,
        onSkip: () => skipped = true,
      );

      await tester.pumpAndSettle();

      // Verify Step 1 is rendered
      expect(find.text('STEP 1 OF 2'), findsOneWidget);
      expect(find.text('Welcome to Step 1'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Skip Tour'), findsOneWidget);
      expect(find.text('Back'), findsNothing);

      // Tap Next to advance to Step 2
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Verify Step 2 is rendered
      expect(find.text('STEP 2 OF 2'), findsOneWidget);
      expect(find.text('Welcome to Step 2'), findsOneWidget);
      expect(find.text('Got it!'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);

      // Tap Back to return to Step 1
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();

      expect(find.text('STEP 1 OF 2'), findsOneWidget);
      expect(find.text('Welcome to Step 1'), findsOneWidget);

      // Tap Skip Tour to dismiss
      await tester.tap(find.text('Skip Tour'));
      await tester.pumpAndSettle();

      expect(skipped, isTrue);
      expect(completed, isFalse);
      expect(find.text('Welcome to Step 1'), findsNothing);
    });

    testWidgets('Step 3 tooltip never overlaps a tall section target in the middle of the screen',
        (tester) async {
      final step3Key = GlobalKey();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 260),
                  Container(
                    key: step3Key,
                    height: 146,
                    width: 340,
                    color: Colors.teal,
                    child: const Text('All Categories Strip'),
                  ),
                  const SizedBox(height: 500),
                ],
              ),
            ),
          ),
        ),
      );

      final BuildContext context = tester.element(find.byType(Scaffold));
      CoachMarksController.show(
        context: context,
        steps: [
          CoachMarkStep(
            targetKey: step3Key,
            title: 'Clinical Specialties',
            description: 'Explore targeted care across departments.',
            icon: LucideIcons.layoutGrid,
          ),
        ],
      );

      await tester.pumpAndSettle();

      final targetRect = tester.getRect(find.byKey(step3Key));
      final cardRect = tester.getRect(find.text('Clinical Specialties'));
      // Verify the tooltip text is positioned cleanly outside the target cutout
      expect(cardRect.overlaps(targetRect), isFalse);
      CoachMarksController.dismiss();
    });
  });

  group('PushNotificationService Unit Tests', () {
    test('syncUnreadNotifications deduplicates notifications across sync calls', () async {
      final service = PushNotificationService();

      final items = [
        NotificationModel(
          id: '101',
          title: 'Appointment Confirmed',
          body: 'Your session with Dr. Sharma is confirmed.',
          createdAt: DateTime.now(),
          read: false,
        ),
        NotificationModel(
          id: '100',
          title: 'Welcome',
          body: 'Welcome to PhysioPrime',
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
          read: true,
        ),
      ];

      await service.syncUnreadNotifications(items);
      expect(service.deliveredIds, containsAll(['101', '100']));

      // Syncing again with the same unread item does not re-trigger
      final secondCount = await service.syncUnreadNotifications(items);
      expect(secondCount, equals(0));
    });
  });
}
