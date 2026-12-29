import '../models/profile.dart';

const profileActivityLevels = [
  'Inactive',
  'Lightly active',
  'Moderately active',
  'Very active',
];

// Adult 2023 DRI Estimated Energy Requirement equations, Table 5-16:
// https://www.ncbi.nlm.nih.gov/books/n/nap26818/pdf/#page=117
int? estimateMaintenanceCalories({
  required EnergySex? sex,
  required int? ageYears,
  required double? heightCm,
  required double? weightKg,
  required String activity,
}) {
  if (ageYears == null ||
      ageYears < 19 ||
      ageYears > 120 ||
      heightCm == null ||
      !heightCm.isFinite ||
      heightCm < 80 ||
      heightCm > 260 ||
      weightKg == null ||
      !weightKg.isFinite ||
      weightKg < 20 ||
      weightKg > 500) {
    return null;
  }

  final coefficients = switch ((sex, activity)) {
    (EnergySex.female, 'Inactive') => (584.90, 7.01, 5.72, 11.71),
    (EnergySex.female, 'Lightly active') => (575.77, 7.01, 6.60, 12.14),
    (EnergySex.female, 'Moderately active') => (710.25, 7.01, 6.54, 12.34),
    (EnergySex.female, 'Very active') => (511.83, 7.01, 9.07, 12.56),
    (EnergySex.male, 'Inactive') => (753.07, 10.83, 6.50, 14.10),
    (EnergySex.male, 'Lightly active') => (581.47, 10.83, 8.30, 14.94),
    (EnergySex.male, 'Moderately active') => (1004.82, 10.83, 6.52, 15.91),
    (EnergySex.male, 'Very active') => (-517.88, 10.83, 15.61, 19.11),
    _ => null,
  };
  if (coefficients == null) return null;
  final (intercept, ageFactor, heightFactor, weightFactor) = coefficients;
  final kcal =
      intercept -
      ageFactor * ageYears +
      heightFactor * heightCm +
      weightFactor * weightKg;
  return kcal > 0 ? kcal.round() : null;
}
