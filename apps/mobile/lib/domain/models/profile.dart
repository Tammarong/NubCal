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
