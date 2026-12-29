import '../models/coach.dart';

abstract interface class CoachRepository {
  Future<List<CoachChatInfo>> listCoachChats();
  Future<CoachChat?> loadCoachChat(String id);
  Future<void> saveCoachChat(CoachChat chat);
  Future<void> deleteCoachChat(String id);
}
