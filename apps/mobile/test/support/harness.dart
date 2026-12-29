import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nubcal/app/app.dart';
import 'package:nubcal/data/fixtures/fixture_steps.dart';
import 'package:nubcal/data/local/starter_foods.dart';
import 'package:nubcal/di/dependencies.dart';
import 'package:nubcal/domain/models/activity_day.dart';
import 'package:nubcal/domain/models/calendar.dart';
import 'package:nubcal/domain/models/coach.dart';
import 'package:nubcal/domain/models/meal.dart';
import 'package:nubcal/domain/models/profile.dart';
import 'package:nubcal/domain/models/steps.dart';
import 'package:nubcal/domain/repositories/coach_repository.dart';
import 'package:nubcal/domain/repositories/meal_repository.dart';
import 'package:nubcal/domain/repositories/profile_repository.dart';
import 'package:nubcal/domain/repositories/steps_repository.dart';
import 'package:nubcal/domain/services/ai_service.dart';
import 'package:nubcal/domain/services/meal_photo_source.dart';
import 'package:nubcal/domain/services/steps_source.dart';

Finder pageScroll() => find
    .byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    )
    .first;

const savedProfile = Profile(
  goal: 'Build a healthy routine',
  activity: 'Lightly active',
  foodPreference: 'Vegetarian',
  stepTarget: 7000,
  calorieTarget: 2100,
);

Future<void> startApp(
  WidgetTester tester,
  MemoryRepository repository,
  AiService ai, {
  Size size = const Size(400, 860),
  StepsSource steps = const FixtureSteps(),
  MealPhotoSource photos = const NoPhotos(),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        profileRepositoryProvider.overrideWithValue(repository),
        mealRepositoryProvider.overrideWithValue(repository),
        stepsRepositoryProvider.overrideWithValue(repository),
        coachRepositoryProvider.overrideWithValue(repository),
        mealPhotoSourceProvider.overrideWithValue(photos),
        aiServiceProvider.overrideWithValue(ai),
        stepsSourceProvider.overrideWithValue(steps),
      ],
      child: const NubCalApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Opens a tab by its icon in the bottom bar.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip(label));
  await tester.pumpAndSettle();
}

/// Opens the editor from the add button, ready for a photo.
Future<void> addByPhoto(WidgetTester tester) async {
  await openTab(tester, 'Add meal');
  await tester.tap(find.text('Add Food via Photo'));
  await tester.pumpAndSettle();
}

/// Swipes the Home globe to its next page.
Future<void> nextGlobePage(WidgetTester tester) async {
  await tester.fling(find.byType(PageView), const Offset(-200, 0), 1000);
  await tester.pumpAndSettle();
}

class MemoryRepository
    implements
        ProfileRepository,
        MealRepository,
        StepsRepository,
        CoachRepository {
  Profile? profile;
  final meals = <String, Meal>{};
  final steps = <String, StepCount>{};
  final chats = <String, CoachChat>{};

  @override
  Future<Profile?> loadProfile() async => profile;

  @override
  Future<void> saveProfile(Profile profile) async => this.profile = profile;

  @override
  Future<List<Meal>> mealsFor(DateTime day) async =>
      meals.values.where((meal) => dayKey(day) == dayKey(meal.day)).toList();

  @override
  Future<List<Meal>> recentMeals({int limit = 30}) async =>
      meals.values.toList().reversed.take(limit).toList();

  @override
  Future<void> saveMeal(Meal meal) async =>
      meals.putIfAbsent(meal.id, () => meal);

  @override
  Future<List<Food>> foods() async => starterFoods;

  @override
  Future<Map<String, StepCount>> stepsFor(List<DateTime> dates) async => steps;

  @override
  Future<void> saveSteps(Map<String, StepCount> newSteps) async =>
      steps.addAll(newSteps);

  @override
  Future<List<CoachChatInfo>> listCoachChats() async =>
      [for (final chat in chats.values.toList().reversed) chat.info]
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  @override
  Future<CoachChat?> loadCoachChat(String id) async => chats[id];

  @override
  Future<void> saveCoachChat(CoachChat chat) async =>
      chats[chat.info.id] = chat;

  @override
  Future<void> deleteCoachChat(String id) async => chats.remove(id);

  @override
  Future<Map<String, ActivityDay>> mealHistory() async => {
    for (final day in {for (final meal in meals.values) dayKey(meal.day)})
      day: ActivityDay(
        meals: meals.values.where((meal) => dayKey(meal.day) == day).length,
        foods: {
          for (final meal in meals.values)
            if (dayKey(meal.day) == day)
              for (final portion in meal.portions) portion.name.toLowerCase(),
        },
      ),
  };

  @override
  Future<Map<String, StepCount>> stepHistory() async => steps;
}

class NoPhotos implements MealPhotoSource {
  const NoPhotos();

  @override
  Future<MealPhoto?> takePhoto() async => null;

  @override
  Future<MealPhoto?> chooseFromGallery() async => null;

  @override
  Future<MealPhoto?> recoverLostPhoto() async => null;
}

/// A meal logged [daysAgo] days before today.
Meal mealOn(int daysAgo, String id, {List<String> foods = const ['Rice']}) =>
    Meal(
      id: id,
      day: addDays(dayOnly(DateTime.now()), -daysAgo),
      type: 'Lunch',
      portions: [for (final food in foods) Portion(food, 100, 130)],
    );
