import 'dart:typed_data';

import '../../domain/models/coach.dart';
import '../../domain/models/meal.dart';
import '../../domain/services/ai_service.dart';

/// Used when no AI server is configured. Local logging keeps working.
class OfflineAi implements AiService {
  const OfflineAi();

  @override
  bool get usesFixtures => false;

  @override
  Future<List<FoodEstimate>> scan(Uint8List image) async =>
      throw const AiUnavailable();

  @override
  Future<String> coach(List<ChatTurn> turns) async =>
      throw const AiUnavailable();
}
