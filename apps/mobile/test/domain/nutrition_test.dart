import 'package:flutter_test/flutter_test.dart';
import 'package:nubcal/domain/models/meal.dart';
import 'package:nubcal/domain/models/profile.dart';
import 'package:nubcal/domain/use_cases/maintenance_energy.dart';

void main() {
  test('a confirmed portion keeps its calorie estimate', () {
    const portion = Portion('Rice', 150, 130);
    expect(portion.isValid, true);
    expect(portion.kcal, 195);
    expect(const Portion('Rice', 0, 130).isValid, false);
    expect(const Portion('Rice', double.nan, 130).isValid, false);
  });

  test('maintenance estimates use the selected adult DRI equation', () {
    int? estimate(EnergySex? sex, String activity, int age) =>
        estimateMaintenanceCalories(
          sex: sex,
          ageYears: age,
          heightCm: 175,
          weightKg: 70,
          activity: activity,
        );
    expect(estimate(EnergySex.male, 'Lightly active', 30), 2755);
    expect(estimate(EnergySex.male, 'Very active', 30), 3227);
    expect(estimate(EnergySex.female, 'Inactive', 30), 2195);
    expect(estimate(EnergySex.female, 'Inactive', 18), isNull);
    expect(estimate(null, 'Inactive', 30), isNull);
  });
}
