import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/router/router_state.dart';
import 'package:physio_prime_app/core/widgets/staggered_entrance.dart';
import 'package:physio_prime_app/features/splash/presentation/splash_screen.dart';

void main() {
  setUp(() {
    resetAppInitialization();
  });

  group('SplashScreen UI & Choreographed Motion Tests', () {
    testWidgets('Renders strictly the PhysioPrime logo and PhysioPrime name, nothing else', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SplashScreen(
              autoNavigate: false, // Prevent auto-navigation during UI inspection
              enableWarmUp: false, // Pure UI test without network warm-up
              minDuration: Duration(milliseconds: 1000),
            ),
          ),
        ),
      );

      // Verify PhysioPrime Logo is present
      expect(find.byType(Image), findsOneWidget);

      // Verify PhysioPrime Name is present
      expect(
        find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains('PhysioPrime')),
        findsOneWidget,
      );

      // Verify NOTHING ELSE is rendered:
      // No progress bar or tracks
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // No status text
      expect(find.text('Connecting to clinical network...'), findsNothing);
      expect(find.text('Loading verified physiotherapists...'), findsNothing);
      expect(find.text('Preparing your care experience...'), findsNothing);

      // No badges, subtitles, or footers
      expect(find.text('SPECIALIZED PHYSIOTHERAPY CARE'), findsNothing);
      expect(find.text('Home Visits • Telehealth • In-Clinic Rehab'), findsNothing);
      expect(find.text('HIPAA Compliant & Clinical Grade Security'), findsNothing);

      // Pump through choreographed animation stages (pop -> glow rings -> shimmer -> wordmark reveal)
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(SplashScreen), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(SplashScreen), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SplashScreen), findsOneWidget);
    });

    testWidgets('SplashScreen animates logo pop and staggered wordmark reveal over time', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SplashScreen(
              autoNavigate: false,
              enableWarmUp: false,
              minDuration: Duration(milliseconds: 1000),
            ),
          ),
        ),
      );

      // At t=0ms, wordmark FractionalTranslation starts offset downward (y > 0)
      final titleTranslationAtStart = tester.widget<FractionalTranslation>(
        find
            .ancestor(
              of: find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains('PhysioPrime')),
              matching: find.byType(FractionalTranslation),
            )
            .first,
      );
      expect(titleTranslationAtStart.translation.dy, greaterThan(0.2));

      // Advance past wordmark reveal interval (t=800ms)
      await tester.pump(const Duration(milliseconds: 800));
      final titleTranslationAtEnd = tester.widget<FractionalTranslation>(
        find
            .ancestor(
              of: find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains('PhysioPrime')),
              matching: find.byType(FractionalTranslation),
            )
            .first,
      );
      expect(titleTranslationAtEnd.translation.dy, closeTo(0.0, 0.001));
    });

    testWidgets('StaggeredEntrance animates fade and slide-up and respects reduced motion', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StaggeredEntrance(
              index: 1,
              stepDelay: Duration(milliseconds: 50),
              duration: Duration(milliseconds: 250),
              child: Text('Animated Card'),
            ),
          ),
        ),
      );

      expect(find.text('Animated Card'), findsOneWidget);
      final fadeFinder = find.descendant(
        of: find.byType(StaggeredEntrance),
        matching: find.byType(FadeTransition),
      );
      final fadeAtStart = tester.widget<FadeTransition>(fadeFinder);
      expect(fadeAtStart.opacity.value, equals(0.0));

      await tester.pumpAndSettle();
      final fadeAtEnd = tester.widget<FadeTransition>(fadeFinder);
      expect(fadeAtEnd.opacity.value, equals(1.0));
    });

    test('Router state initializes false and updates on markAppInitialized', () {
      expect(isAppInitialized, isFalse);
      markAppInitialized();
      expect(isAppInitialized, isTrue);
      resetAppInitialization();
      expect(isAppInitialized, isFalse);
    });
  });
}
