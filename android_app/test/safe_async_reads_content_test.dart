import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/router/app_router.dart';
import 'package:physio_prime_app/features/content/presentation/blog_detail_screen.dart';
import 'package:physio_prime_app/features/doctors/domain/doctor_model.dart';
import 'package:physio_prime_app/features/doctors/presentation/doctor_detail_screen.dart';
import 'package:physio_prime_app/features/doctors/providers/doctors_provider.dart';

void main() {
  setUp(() {
    markAppInitialized();
  });

  testWidgets('BlogDetailScreen builds when post failed', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          blogDetailProvider('knee-pain').overrideWith(
            (ref) => Future<Map<String, dynamic>?>.error(StateError('boom')),
          ),
        ],
        child: const MaterialApp(home: BlogDetailScreen(slug: 'knee-pain')),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(BlogDetailScreen), findsOneWidget);
  });

  testWidgets('DoctorDetailScreen builds when detail failed', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          doctorDetailProvider('dr-test').overrideWith(
            (ref) => Future<DoctorModel>.error(StateError('boom')),
          ),
        ],
        child: const MaterialApp(home: DoctorDetailScreen(slug: 'dr-test')),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(DoctorDetailScreen), findsOneWidget);
  });
}
