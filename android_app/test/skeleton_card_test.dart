import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/widgets/skeleton_card.dart';

void main() {
  testWidgets('SkeletonCard renders a rounded placeholder without overflow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SkeletonCard(key: Key('skeleton'), width: 160, height: 72),
          ),
        ),
      ),
    );

    final container = tester.widget<Container>(
      find.descendant(of: find.byKey(const Key('skeleton')), matching: find.byType(Container)),
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.borderRadius, equals(BorderRadius.circular(12)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SkeletonCard stops pulsing when animations are disabled', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: Center(
              child: SkeletonCard(key: Key('skeleton'), width: 160, height: 72),
            ),
          ),
        ),
      ),
    );

    final context = tester.element(find.byKey(const Key('skeleton')));
    expect(MediaQuery.maybeOf(context)?.disableAnimations, isTrue);
    final opacity = tester.widget<Opacity>(
      find.descendant(of: find.byKey(const Key('skeleton')), matching: find.byType(Opacity)),
    );
    expect(opacity.opacity, equals(0.6));
    expect(tester.takeException(), isNull);
  });
}
