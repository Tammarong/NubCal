import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nubcal/data/fixtures/fixture_ai.dart';
import 'package:nubcal/domain/models/profile.dart';

import '../support/harness.dart';

void main() {
  testWidgets('Profile saves measurements and an explicitly chosen target', (
    tester,
  ) async {
    final repository = MemoryRepository()..profile = savedProfile;
    await startApp(tester, repository, const FixtureAi());
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    Future<void> enter(String label, String value) async {
      final field = find.widgetWithText(TextFormField, label);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pumpAndSettle();
    }

    await enter('Weight', '70');
    await enter('Height', '175');
    await enter('Age', '30');
    final sex = find.widgetWithText(
      DropdownButtonFormField<String>,
      'Sex used for the estimate',
    );
    await tester.ensureVisible(sex);
    await tester.tap(sex);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Male').last);
    await tester.pumpAndSettle();

    expect(find.text('Estimated maintenance: 2,755 kcal/day'), findsOneWidget);
    expect(repository.profile?.calorieTarget, 2100);
    final apply = find.text('Use as calorie target');
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    final save = find.text('Save profile');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    final saved = repository.profile!;
    expect(saved.weightKg, 70);
    expect(saved.heightCm, 175);
    expect(saved.ageYears, 30);
    expect(saved.energySex, EnergySex.male);
    expect(saved.calorieTarget, 2755);
    expect(saved.shareProfileWithCoach, isFalse);
  });
}
