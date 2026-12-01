import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nubcal/application.dart';
import 'package:nubcal/data/ai.dart';
import 'package:nubcal/data/local_repository.dart';
import 'package:nubcal/data/walking.dart';
import 'package:nubcal/domain/maintenance_energy.dart';
import 'package:nubcal/domain/models.dart';
import 'package:nubcal/domain/ports.dart';
import 'package:nubcal/main.dart';
import 'package:nubcal/ui/coach_history.dart';
import 'package:nubcal/ui/meals_screen.dart';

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

  test('Coach preview uses dietary context only for meal questions', () async {
    const ai = FixtureAi();
    const context = '$coachProfileContextHeading\nFood preference: Vegan';
    final workout = await ai.coach([
      (fromUser: true, text: 'Suggest an easy workout.$context'),
    ]);
    final meal = await ai.coach([
      (fromUser: true, text: 'Suggest an easy lunch.$context'),
    ]);
    expect(workout, contains('easy session'));
    expect(meal, contains('tofu and steamed vegetables'));
  });

  test('Gemini queue errors and invalid portion responses are safe', () async {
    final origin = Uri.parse('http://127.0.0.1:8787');
    final quota = GeminiProxy(
      origin,
      MockClient((_) async => http.Response('{}', 429)),
    );
    await expectLater(
      quota.coach([(fromUser: true, text: 'Suggest lunch')]),
      throwsA(
        isA<AiUnavailable>().having(
          (value) => value.quotaReached,
          'quota',
          true,
        ),
      ),
    );
    final invalid = GeminiProxy(
      origin,
      MockClient(
        (_) async =>
            http.Response('{"items":[{"name":"rice","grams":-10}]}', 200),
      ),
    );
    await expectLater(
      invalid.scan(Uint8List(0)),
      throwsA(isA<AiUnavailable>()),
    );
  });

  testWidgets('set up, correct a sample meal, save and reopen Home', (
    tester,
  ) async {
    final repository = _MemoryRepository();
    await _start(tester, repository, const FixtureAi());
    await tester.scrollUntilVisible(
      find.text('Save and continue'),
      100,
      scrollable: _pageScroll(),
    );
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();
    expect(repository.profile?.stepTarget, 7000);
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.tap(find.text('Scan meal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try sample meal'));
    await tester.pumpAndSettle();
    final save = find.text('Save meal');
    final saveY = tester.getCenter(save).dy;
    final grams = find.widgetWithText(TextFormField, 'Portion (g)').first;
    await tester.scrollUntilVisible(grams, 120, scrollable: _pageScroll());
    await tester.enterText(grams, '100');
    expect(tester.getCenter(save).dy, saveY);
    await tester.scrollUntilVisible(save, 220, scrollable: _pageScroll());
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repository.meals.values.single.kcal, closeTo(344.5, .001));
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('345'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await _start(tester, repository, const FixtureAi());
    expect(find.text('345'), findsOneWidget);
  });

  testWidgets('Dashboard uses the selected day for its totals and meal entry', (
    tester,
  ) async {
    final today = dayOnly(DateTime.now());
    final yesterday = addDays(today, -1);
    final repository = _MemoryRepository()
      ..profile = _profile
      ..meals['today'] = Meal(
        id: 'today',
        day: today,
        type: 'Lunch',
        portions: const [Portion('Soup', 100, 110)],
      )
      ..meals['earlier'] = Meal(
        id: 'earlier',
        day: yesterday,
        type: 'Dinner',
        portions: const [Portion('Rice bowl', 100, 315)],
      );
    await _start(tester, repository, const FixtureAi());
    expect(find.text('110'), findsOneWidget);
    final locale = MaterialLocalizations.of(
      tester.element(find.text('Welcome back')),
    );
    await tester.tap(find.bySemanticsLabel(locale.formatFullDate(yesterday)));
    await tester.pumpAndSettle();
    expect(find.text('315'), findsOneWidget);
    expect(find.text('110'), findsNothing);
    await tester.tap(find.text('Add manually'));
    await tester.pumpAndSettle();
    final editor = tester.widget<MealEditor>(find.byType(MealEditor));
    expect(editor.start.day, yesterday);
    expect(editor.start.scan, isFalse);
  });

  testWidgets('Coach retains a draft when the API returns 429', (tester) async {
    final repository = _MemoryRepository()..profile = _profile;
    final quota = GeminiProxy(
      Uri.parse('http://127.0.0.1:8787'),
      MockClient((_) async => http.Response('{}', 429)),
    );
    await _start(tester, repository, quota);
    await tester.tap(find.text('AI Coach'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nutrition'));
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(find.text('AI limit reached. Try again later.'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Suggest a simple lunch with rice and vegetables.',
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await _start(tester, repository, quota);
    await tester.tap(find.text('AI Coach'));
    await tester.pumpAndSettle();
    expect(find.text('Your last message is ready to resend.'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Suggest a simple lunch with rice and vegetables.',
    );
  });

  testWidgets('Coach restores, searches and deletes local conversations', (
    tester,
  ) async {
    final repository = _MemoryRepository()..profile = _profile;
    final ai = GeminiProxy(
      Uri.parse('http://127.0.0.1:8787'),
      MockClient((request) async {
        final prompt =
            (jsonDecode(request.body)['messages'] as List).last['text'];
        return http.Response(
          jsonEncode({'text': 'Reply to $prompt'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    Future<void> openCoach() async {
      await tester.tap(find.text('AI Coach'));
      await tester.pumpAndSettle();
    }

    Future<void> send(String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
    }

    await _start(tester, repository, ai);
    await openCoach();
    await send('ไอเดียอาหารกลางวันสำหรับวันทำงาน');
    await tester.tap(find.byTooltip('New chat'));
    await tester.pumpAndSettle();
    await send('Workout idea');
    expect(repository.chats.length, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await _start(tester, repository, ai, size: const Size(320, 720));
    await openCoach();
    expect(find.text('Reply to Workout idea'), findsOneWidget);

    Future<Finder> search(String query) async {
      await tester.tap(find.byTooltip('Chat history'));
      await tester.pumpAndSettle();
      final sheet = find.byType(CoachHistorySheet);
      final search = find.descendant(
        of: sheet,
        matching: find.byType(TextField),
      );
      await tester.enterText(search, query);
      await tester.pumpAndSettle();
      return sheet;
    }

    final history = await search('อาหาร');
    expect(
      find.descendant(of: history, matching: find.text('Workout idea')),
      findsNothing,
    );
    await tester.tap(
      find.descendant(
        of: history,
        matching: find.text('ไอเดียอาหารกลางวันสำหรับวันทำงาน'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Reply to ไอเดียอาหารกลางวันสำหรับวันทำงาน'),
      findsOneWidget,
    );

    await search('Workout');
    await tester.tap(find.byTooltip('Conversation options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(repository.chats.length, 1);
    expect(
      find.text('Reply to ไอเดียอาหารกลางวันสำหรับวันทำงาน'),
      findsOneWidget,
    );
  });

  testWidgets('Profile saves measurements and an explicitly chosen target', (
    tester,
  ) async {
    final repository = _MemoryRepository()..profile = _profile;
    await _start(tester, repository, const FixtureAi());
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    Future<void> enter(String label, String value) async {
      final field = find.widgetWithText(TextFormField, label);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pumpAndSettle();
    }

    await enter('Weight', '70');
    await enter('Height', '175');
    await enter('Age', '30');
    final sex = find.widgetWithText(
      DropdownButtonFormField<String>,
      'Sex used for the estimate',
    );
    await tester.ensureVisible(sex);
    await tester.tap(sex);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Male').last);
    await tester.pumpAndSettle();

    expect(find.text('Estimated maintenance: 2,755 kcal/day'), findsOneWidget);
    expect(repository.profile?.calorieTarget, 2100);
    final apply = find.text('Use as calorie target');
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    final save = find.text('Save profile');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    final saved = repository.profile!;
    expect(saved.weightKg, 70);
    expect(saved.heightCm, 175);
    expect(saved.ageYears, 30);
    expect(saved.energySex, EnergySex.male);
    expect(saved.calorieTarget, 2755);
    expect(saved.shareProfileWithCoach, isFalse);
  });

  testWidgets('Coach shares only approved fields and stops after opt-out', (
    tester,
  ) async {
    final repository = _MemoryRepository()
      ..profile = const Profile(
        goal: 'Get more active',
        activity: 'Very active',
        foodPreference: 'Vegan',
        stepTarget: 7000,
        calorieTarget: 2375,
        weightKg: 64.7,
        heightCm: 172.5,
        ageYears: 37,
        energySex: EnergySex.female,
      );
    final requests = <List<dynamic>>[];
    final ai = GeminiProxy(
      Uri.parse('http://127.0.0.1:8787'),
      MockClient((request) async {
        requests.add(jsonDecode(request.body)['messages'] as List<dynamic>);
        return http.Response(
          '{"text":"Sample answer tailored to Vegan."}',
          200,
        );
      }),
    );
    await _start(tester, repository, ai);

    Future<void> send() async {
      await tester.tap(find.text('AI Coach'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Suggest a meal');
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
    }

    Future<void> toggleSharing() async {
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      final sharing = find.byType(SwitchListTile);
      await tester.ensureVisible(sharing);
      await tester.tap(sharing);
      final save = find.text('Save profile');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    }

    await send();
    expect(requests.last.single['text'], 'Suggest a meal');
    await toggleSharing();
    expect(repository.profile?.shareProfileWithCoach, isTrue);
    await send();
    expect(
      requests.last.single['text'],
      'Suggest a meal\n\nSaved profile for context:'
      '\nGoal: Get more active'
      '\nActivity level: Very active'
      '\nFood preference: Vegan'
      '\nUser-selected calorie target: 2375 kcal/day',
    );

    await toggleSharing();
    expect(repository.profile?.shareProfileWithCoach, isFalse);
    await send();
    expect(requests.last.single['text'], 'Suggest a meal');
  });

  testWidgets('five tabs fit a narrow phone at enlarged text size', (
    tester,
  ) async {
    final repository = _MemoryRepository()..profile = _profile;
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _start(
      tester,
      repository,
      const FixtureAi(),
      size: const Size(320, 780),
    );
    for (final label in ['Meals', 'Walking', 'AI Coach', 'Profile', 'Home']) {
      final bar = find.byType(NavigationBar);
      await tester.tap(find.descendant(of: bar, matching: find.text(label)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    final addMeal = find.text('Add manually');
    await tester.scrollUntilVisible(addMeal, 150, scrollable: _pageScroll());
    await tester.pumpAndSettle();
    await tester.tap(addMeal);
    await tester.pumpAndSettle();
    expect(find.byType(MealEditor), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Finder _pageScroll() => find
    .byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    )
    .first;

const _profile = Profile(
  goal: 'Build a healthy routine',
  activity: 'Lightly active',
  foodPreference: 'Vegetarian',
  stepTarget: 7000,
  calorieTarget: 2100,
);

Future<void> _start(
  WidgetTester tester,
  _MemoryRepository repository,
  NubCalAi ai, {
  Size size = const Size(400, 860),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        repositoryProvider.overrideWithValue(repository),
        aiProvider.overrideWithValue(ai),
        stepsSourceProvider.overrideWithValue(const FixtureSteps()),
      ],
      child: const NubCalApp(),
    ),
  );
  await tester.pumpAndSettle();
}

class _MemoryRepository implements NubCalRepository {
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
  Future<void> close() async {}
}
