import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../domain/models/coach.dart';
import '../../domain/repositories/coach_repository.dart';
import 'app_database.dart';

class SqliteCoachRepository implements CoachRepository {
  const SqliteCoachRepository(this._database);

  final AppDatabase _database;

  CoachChatInfo _coachInfo(Map<String, Object?> row) => CoachChatInfo(
    row['id'] as String,
    row['title'] as String,
    DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
  );

  @override
  Future<List<CoachChatInfo>> listCoachChats() async {
    final rows = await (await _database.connection).query(
      'coach_chats',
      columns: ['id', 'title', 'updated_at'],
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(_coachInfo).toList();
  }

  @override
  Future<CoachChat?> loadCoachChat(String id) async {
    final rows = await (await _database.connection).query(
      'coach_chats',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    final exchanges = jsonDecode(row['exchanges'] as String) as List<dynamic>;
    return CoachChat(
      _coachInfo(row),
      exchanges: [
        for (final exchange in exchanges)
          (
            prompt: exchange['prompt'] as String,
            reply: exchange['reply'] as String,
            usedProfile: exchange['usedProfile'] as bool,
          ),
      ],
      pendingPrompt: row['pending_prompt'] as String?,
    );
  }

  @override
  Future<void> saveCoachChat(CoachChat chat) async {
    await (await _database.connection).insert('coach_chats', {
      'id': chat.info.id,
      'title': chat.info.title,
      'updated_at': chat.info.updatedAt.millisecondsSinceEpoch,
      'exchanges': jsonEncode([
        for (final exchange in chat.exchanges)
          {
            'prompt': exchange.prompt,
            'reply': exchange.reply,
            'usedProfile': exchange.usedProfile,
          },
      ]),
      'pending_prompt': chat.pendingPrompt,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteCoachChat(String id) async {
    await (await _database.connection).delete(
      'coach_chats',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
