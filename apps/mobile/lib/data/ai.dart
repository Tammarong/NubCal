import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../domain/models.dart';
import '../domain/ports.dart';

class FixtureAi implements NubCalAi {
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

class GeminiProxy implements NubCalAi {
  GeminiProxy(this.origin, this.client);

  final Uri origin;
  final http.Client client;

  @override
  bool get usesFixtures => false;

  Future<Map<String, dynamic>> _post(String path, Object body) async {
    try {
      final response = await client
          .post(
            origin.resolve(path),
            headers: {'content-type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 25));
      if (response.statusCode == 429) {
        throw const AiUnavailable(quotaReached: true);
      }
      if (response.statusCode != 200) throw const AiUnavailable();
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } on AiUnavailable {
      rethrow;
    } catch (_) {
      throw const AiUnavailable();
    }
  }

  @override
  Future<List<FoodEstimate>> scan(Uint8List image) async {
    final response = await _post('/meal-scan', {'image': base64Encode(image)});
    final items = response['items'];
    if (items is! List || items.isEmpty || items.length > 8) {
      throw const AiUnavailable();
    }
    final estimates = <FoodEstimate>[];
    for (final item in items) {
      if (item is! Map<String, dynamic>) throw const AiUnavailable();
      final name = item['name'];
      final grams = item['grams'];
      if (name is! String ||
          grams is! num ||
          !Portion(name, grams.toDouble(), 0).isValid) {
        throw const AiUnavailable();
      }
      estimates.add(FoodEstimate(name, grams.toDouble()));
    }
    return estimates;
  }

  @override
  Future<String> coach(List<ChatTurn> turns) async {
    final response = await _post('/coach', {
      'messages': turns
          .map(
            (turn) => {
              'role': turn.fromUser ? 'user' : 'model',
              'text': turn.text,
            },
          )
          .toList(),
    });
    final text = response['text'];
    if (text is! String || text.trim().isEmpty) throw const AiUnavailable();
    return text.trim();
  }
}
