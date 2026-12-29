import '../models/profile.dart';

const coachProfileContextHeading = '\n\nSaved profile for context:';

/// The part of the profile the user agreed to send with Coach messages.
///
/// Body measurements are never included.
String coachProfileContext(Profile? profile) {
  if (profile == null || !profile.shareProfileWithCoach) return '';
  final target = profile.calorieTarget;
  return '$coachProfileContextHeading\nGoal: ${profile.goal}'
      '\nActivity level: ${profile.activity}'
      '\nFood preference: ${profile.foodPreference}'
      '${target == null ? '' : '\nUser-selected calorie target: $target kcal/day'}';
}
