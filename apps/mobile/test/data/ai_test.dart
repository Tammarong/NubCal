import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nubcal/data/fixtures/fixture_ai.dart';
import 'package:nubcal/data/remote/gemini_proxy.dart';
import 'package:nubcal/domain/services/ai_service.dart';
import 'package:nubcal/domain/use_cases/coach_context.dart';

void main() {
  test('Coach preview uses dietary context only for meal questions', () async {
    const ai = FixtureAi();
    const context = '$coachProfileContextHeading\nFood preference: Vegan';
    final workout = await ai.coach([
      (fromUser: true, text: 'Suggest an easy workout.$context'),
    ]);
    final meal = await ai.coach([
      (fromUser: true, text: 'Suggest an easy lunch.$context'),
    ]);
    expect(workout, contains('easy session'));
    expect(meal, contains('tofu and steamed vegetables'));
  });

  test('Gemini queue errors and invalid portion responses are safe', () async {
    final origin = Uri.parse('http://127.0.0.1:8787');
    final quota = GeminiProxy(
      origin,
      MockClient((_) async => http.Response('{}', 429)),
    );
    await expectLater(
      quota.coach([(fromUser: true, text: 'Suggest lunch')]),
      throwsA(
        isA<AiUnavailable>().having(
          (value) => value.quotaReached,
          'quota',
          true,
        ),
      ),
    );
    final invalid = GeminiProxy(
      origin,
      MockClient(
        (_) async =>
            http.Response('{"items":[{"name":"rice","grams":-10}]}', 200),
      ),
    );
    await expectLater(
      invalid.scan(Uint8List(0)),
      throwsA(isA<AiUnavailable>()),
    );
  });
}
