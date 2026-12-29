import 'dart:typed_data';

import '../../domain/models/coach.dart';
import '../../domain/models/meal.dart';
import '../../domain/services/ai_service.dart';
import '../../domain/use_cases/coach_context.dart';

class FixtureAi implements AiService {
  const FixtureAi();

  @override
  bool get usesFixtures => true;

  @override
  Future<List<FoodEstimate>> scan(Uint8List image) async => const [
    FoodEstimate('Cooked jasmine rice', 150),
    FoodEstimate('Stir-fried basil chicken', 110),
  ];

  @override
  Future<String> coach(List<ChatTurn> turns) async {
    final request = turns.last.text;
    final question = request
        .split(coachProfileContextHeading)
        .first
        .toLowerCase();
    if (question.contains('meal') ||
        question.contains('food') ||
        question.contains('lunch') ||
        question.contains('nutrition')) {
      final text = request.toLowerCase();
      final protein = text.contains('vegetarian') || text.contains('vegan')
          ? 'tofu'
          : 'tofu or chicken';
      return 'Try a bowl of jasmine rice, $protein and steamed vegetables. '
          'Adjust the portions to your appetite and ingredient preferences.';
    }
    return 'For an easy session, alternate comfortable walking with short breaks. '
        'Finish with a few minutes at a slower pace.';
  }
}
