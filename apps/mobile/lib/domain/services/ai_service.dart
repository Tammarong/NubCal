import 'dart:typed_data';

import '../models/coach.dart';
import '../models/meal.dart';

abstract interface class AiService {
  bool get usesFixtures;
  Future<List<FoodEstimate>> scan(Uint8List image);
  Future<String> coach(List<ChatTurn> turns);
}

class AiUnavailable implements Exception {
  const AiUnavailable({this.quotaReached = false});

  final bool quotaReached;

  String get message => quotaReached
      ? 'AI limit reached. Try again later.'
      : 'AI is temporarily unavailable. Try again later.';
}
