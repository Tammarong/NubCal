import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nubcal/data/remote/gemini_proxy.dart';
import 'package:nubcal/domain/models/profile.dart';
import 'package:nubcal/ui/coach/views/coach_history.dart';

import '../support/harness.dart';

void main() {
  testWidgets('Coach retains a draft when the API returns 429', (tester) async {
    final repository = MemoryRepository()..profile = savedProfile;
    final quota = GeminiProxy(
      Uri.parse('http://127.0.0.1:8787'),
      MockClient((_) async => http.Response('{}', 429)),
    );
    await startApp(tester, repository, quota);
    await tester.tap(find.byTooltip('AI Coach'));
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
    await startApp(tester, repository, quota);
    await tester.tap(find.byTooltip('AI Coach'));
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
    final repository = MemoryRepository()..profile = savedProfile;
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
      await tester.tap(find.byTooltip('AI Coach'));
      await tester.pumpAndSettle();
    }

    Future<void> send(String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
    }

    await startApp(tester, repository, ai);
    await openCoach();
    await send('ไอเดียอาหารกลางวันสำหรับวันทำงาน');
    await tester.tap(find.byTooltip('New chat'));
    await tester.pumpAndSettle();
    await send('Workout idea');
    expect(repository.chats.length, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await startApp(tester, repository, ai, size: const Size(320, 720));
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

  testWidgets('Coach shares only approved fields and stops after opt-out', (
    tester,
  ) async {
    final repository = MemoryRepository()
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
    await startApp(tester, repository, ai);

    Future<void> send() async {
      await openTab(tester, 'Home');
      await tester.tap(find.byTooltip('AI Coach'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Suggest a meal');
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
    }

    Future<void> toggleSharing() async {
      await tester.tap(find.byTooltip('Profile'));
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
}
