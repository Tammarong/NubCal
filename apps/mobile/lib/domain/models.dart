import 'dart:math';

DateTime dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

String dayKey(DateTime date) =>
    dayOnly(date).toIso8601String().split('T').first;

List<DateTime> weekEnding(DateTime lastDay) =>
    List.generate(7, (index) => addDays(lastDay, index - 6));

String newLocalId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 31)}';

class Profile {
  const Profile({
    required this.goal,
    required this.activity,
    required this.foodPreference,
    required this.stepTarget,
    this.calorieTarget,
    this.weightKg,
    this.heightCm,
    this.ageYears,
    this.energySex,
    this.shareProfileWithCoach = false,
  });

  final String goal;
  final String activity;
  final String foodPreference;
  final int stepTarget;
  final int? calorieTarget;
  final double? weightKg;
  final double? heightCm;
  final int? ageYears;
  final EnergySex? energySex;
  final bool shareProfileWithCoach;
}

enum EnergySex { female, male }

class Portion {
  const Portion(this.name, this.grams, this.kcalPer100g);

  final String name;
  final double grams;
  final double kcalPer100g;

  bool get isValid =>
      name.trim().isNotEmpty &&
      name.length <= 100 &&
      grams.isFinite &&
      grams > 0 &&
      grams <= 5000 &&
      kcalPer100g.isFinite &&
      kcalPer100g >= 0 &&
      kcalPer100g <= 1000;

  double get kcal => grams * kcalPer100g / 100;
}

class Meal {
  Meal({
    required this.id,
    required this.day,
    required this.type,
    required List<Portion> portions,
  }) : portions = List.unmodifiable(portions);

  final String id;
  final DateTime day;
  final String type;
  final List<Portion> portions;

  double get kcal => portions.fold(0, (sum, item) => sum + item.kcal);
}

class Food {
  const Food(this.name, this.kcalPer100g);

  final String name;
  final double kcalPer100g;
}

class FoodEstimate {
  const FoodEstimate(this.name, this.grams);

  final String name;
  final double grams;
}

class StepCount {
  const StepCount(this.steps, {this.distanceMeters});

  final int steps;
  final double? distanceMeters;
}

typedef ChatTurn = ({bool fromUser, String text});

const coachProfileContextHeading = '\n\nSaved profile for context:';

class CoachChatInfo {
  const CoachChatInfo(this.id, this.title, this.updatedAt);

  final String id;
  final String title;
  final DateTime updatedAt;
}

typedef CoachExchange = ({String prompt, String reply, bool usedProfile});

class CoachChat {
  const CoachChat(this.info, {this.exchanges = const [], this.pendingPrompt});

  final CoachChatInfo info;
  final List<CoachExchange> exchanges;
  final String? pendingPrompt;

  List<ChatTurn> requestHistory({required bool usesProfile}) {
    return [
      for (final exchange
          in exchanges.reversed
              .takeWhile((exchange) => exchange.usedProfile == usesProfile)
              .take(3)
              .toList()
              .reversed) ...[
        (fromUser: true, text: exchange.prompt),
        (fromUser: false, text: exchange.reply),
      ],
    ];
  }
}
