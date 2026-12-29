import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/dependencies.dart';
import '../../../domain/models/profile.dart';
import '../../../domain/use_cases/maintenance_energy.dart';
import '../../core/state/app_data.dart';

const profileGoals = [
  'Build a healthy routine',
  'Maintain my weight',
  'Get more active',
];

const foodPreferences = ['No preference', 'Vegetarian', 'Vegan', 'Pescatarian'];

/// The profile form as typed. Numbers stay text until the form is saved.
class ProfileState {
  const ProfileState({
    required this.isNew,
    required this.goal,
    required this.activity,
    required this.foodPreference,
    required this.stepTarget,
    required this.calorieTarget,
    required this.weight,
    required this.height,
    required this.age,
    required this.energySex,
    required this.shareWithCoach,
    this.isSaving = false,
    this.error,
  });

  factory ProfileState.from(Profile? profile) => ProfileState(
    isNew: profile == null,
    goal: profile?.goal ?? profileGoals.first,
    activity: profile?.activity ?? 'Lightly active',
    foodPreference: profile?.foodPreference ?? foodPreferences.first,
    stepTarget: '${profile?.stepTarget ?? 7000}',
    calorieTarget: profile?.calorieTarget?.toString() ?? '',
    weight: profile?.weightKg?.toString() ?? '',
    height: profile?.heightCm?.toString() ?? '',
    age: profile?.ageYears?.toString() ?? '',
    energySex: profile?.energySex,
    shareWithCoach: profile?.shareProfileWithCoach ?? false,
  );

  final bool isNew;
  final String goal;
  final String activity;
  final String foodPreference;
  final String stepTarget;
  final String calorieTarget;
  final String weight;
  final String height;
  final String age;
  final EnergySex? energySex;
  final bool shareWithCoach;
  final bool isSaving;
  final String? error;

  int? get maintenanceEstimate => estimateMaintenanceCalories(
    sex: energySex,
    ageYears: int.tryParse(age.trim()),
    heightCm: _parse(height),
    weightKg: _parse(weight),
    activity: activity,
  );

  Profile toProfile() => Profile(
    goal: goal,
    activity: activity,
    foodPreference: foodPreference,
    stepTarget: int.parse(stepTarget.trim()),
    calorieTarget: int.tryParse(calorieTarget.trim()),
    weightKg: _parse(weight),
    heightCm: _parse(height),
    ageYears: int.tryParse(age.trim()),
    energySex: energySex,
    shareProfileWithCoach: shareWithCoach,
  );

  ProfileState copyWith({
    String? goal,
    String? activity,
    String? foodPreference,
    String? stepTarget,
    String? calorieTarget,
    String? weight,
    String? height,
    String? age,
    EnergySex? Function()? energySex,
    bool? shareWithCoach,
    bool? isSaving,
    String? Function()? error,
  }) => ProfileState(
    isNew: isNew,
    goal: goal ?? this.goal,
    activity: activity ?? this.activity,
    foodPreference: foodPreference ?? this.foodPreference,
    stepTarget: stepTarget ?? this.stepTarget,
    calorieTarget: calorieTarget ?? this.calorieTarget,
    weight: weight ?? this.weight,
    height: height ?? this.height,
    age: age ?? this.age,
    energySex: energySex == null ? this.energySex : energySex(),
    shareWithCoach: shareWithCoach ?? this.shareWithCoach,
    isSaving: isSaving ?? this.isSaving,
    error: error == null ? this.error : error(),
  );

  static String? validateStepTarget(String? text) {
    final number = int.tryParse(text?.trim() ?? '');
    return number != null && number > 0 && number <= 100000
        ? null
        : 'Enter a valid positive whole number.';
  }

  static String? validateCalorieTarget(String? text) =>
      (text?.trim().isEmpty ?? true) ? null : validateStepTarget(text);

  static String? validateWeight(String? text) => _validateRange(text, 20, 500);

  static String? validateHeight(String? text) => _validateRange(text, 80, 260);

  static String? validateAge(String? text) {
    if (text == null || text.trim().isEmpty) return null;
    final age = int.tryParse(text.trim());
    return age != null && age >= 1 && age <= 120
        ? null
        : 'Enter a whole number from 1 to 120.';
  }

  static String? _validateRange(String? text, int min, int max) {
    if (text == null || text.trim().isEmpty) return null;
    final number = _parse(text);
    return number != null && number.isFinite && number >= min && number <= max
        ? null
        : 'Enter a value from $min to $max.';
  }

  static double? _parse(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));
}

class ProfileViewModel extends Notifier<ProfileState> {
  // Read once: a reload must not overwrite what the user is typing.
  @override
  ProfileState build() => ProfileState.from(ref.read(profileProvider).value);

  void edit(ProfileState Function(ProfileState) change) =>
      state = change(state);

  /// Saves a form the view has already validated.
  Future<bool> save() async {
    if (state.isSaving) return false;
    state = state.copyWith(isSaving: true, error: () => null);
    try {
      await ref.read(profileRepositoryProvider).saveProfile(state.toProfile());
      if (!ref.mounted) return true;
      ref.invalidate(profileProvider);
      state = state.copyWith(isSaving: false);
      return true;
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          isSaving: false,
          error: () => 'Could not save your profile. Try again.',
        );
      }
      return false;
    }
  }
}

final profileViewModelProvider =
    NotifierProvider.autoDispose<ProfileViewModel, ProfileState>(
      ProfileViewModel.new,
    );
