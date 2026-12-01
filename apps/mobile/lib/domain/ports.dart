import 'dart:typed_data';

import 'models.dart';

abstract interface class NubCalRepository {
  Future<Profile?> loadProfile();
  Future<void> saveProfile(Profile profile);
  Future<List<Meal>> mealsFor(DateTime day);
  Future<void> saveMeal(Meal meal);
  Future<List<Food>> foods();
  Future<Map<String, StepCount>> stepsFor(List<DateTime> dates);
  Future<void> saveSteps(Map<String, StepCount> newSteps);
  Future<List<CoachChatInfo>> listCoachChats();
  Future<CoachChat?> loadCoachChat(String id);
  Future<void> saveCoachChat(CoachChat chat);
  Future<void> deleteCoachChat(String id);
  Future<void> close();
}

abstract interface class NubCalAi {
  bool get usesFixtures;
  Future<List<FoodEstimate>> scan(Uint8List image);
  Future<String> coach(List<ChatTurn> turns);
}

abstract interface class StepsSource {
  bool get usesFixtures;
  Future<WalkingAccess> access({required bool request});
  Future<Map<String, StepCount>> readDays(List<DateTime> days);
}

enum WalkingAccess { allowed, denied, unavailable }

class AiUnavailable implements Exception {
  const AiUnavailable({this.quotaReached = false});

  final bool quotaReached;

  String get message => quotaReached
      ? 'AI limit reached. Try again later.'
      : 'AI is temporarily unavailable. Try again later.';
}
