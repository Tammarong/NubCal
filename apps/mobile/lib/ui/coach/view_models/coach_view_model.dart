import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/dependencies.dart';
import '../../../domain/models/coach.dart';
import '../../../domain/models/local_id.dart';
import '../../../domain/services/ai_service.dart';
import '../../../domain/use_cases/coach_context.dart';
import '../../core/state/app_data.dart';

/// Text the app puts in the composer. Each instance is applied once, so the
/// same text can be suggested again after the user edits it.
class ComposerText {
  ComposerText(this.text);

  final String text;
}

class CoachState {
  const CoachState({
    required this.composer,
    this.recent = const [],
    this.chat,
    this.sending,
    this.error,
    this.isLoading = false,
    this.loadFailed = false,
  });

  final ComposerText composer;
  final List<CoachChatInfo> recent;
  final CoachChat? chat;

  /// The message waiting for a reply.
  final String? sending;
  final String? error;
  final bool isLoading;
  final bool loadFailed;

  bool get isBusy => isLoading || sending != null;
  bool get hasUnsentMessage => chat?.pendingPrompt != null && sending == null;

  CoachState copyWith({
    ComposerText? composer,
    List<CoachChatInfo>? recent,
    CoachChat? Function()? chat,
    String? Function()? sending,
    String? Function()? error,
    bool? isLoading,
    bool? loadFailed,
  }) => CoachState(
    composer: composer ?? this.composer,
    recent: recent ?? this.recent,
    chat: chat == null ? this.chat : chat(),
    sending: sending == null ? this.sending : sending(),
    error: error == null ? this.error : error(),
    isLoading: isLoading ?? this.isLoading,
    loadFailed: loadFailed ?? this.loadFailed,
  );
}

/// Profile text the user currently allows in Coach requests.
final coachContextProvider = Provider<String>(
  (ref) => coachProfileContext(ref.watch(profileProvider).value),
);

final coachMessageLimitProvider = Provider<int>(
  (ref) => 1000 - ref.watch(coachContextProvider).length,
);

class CoachViewModel extends Notifier<CoachState> {
  @override
  CoachState build() {
    unawaited(_load());
    return CoachState(composer: ComposerText(''), isLoading: true);
  }

  Future<void> openChat([String? id]) {
    state = state.copyWith(
      isLoading: true,
      loadFailed: false,
      error: () => null,
    );
    return _load(id);
  }

  Future<void> _load([String? id]) async {
    try {
      final repository = ref.read(coachRepositoryProvider);
      final recent = await repository.listCoachChats();
      final selected = id ?? recent.firstOrNull?.id;
      final chat = selected == null
          ? null
          : await repository.loadCoachChat(selected);
      if (selected != null && chat == null) throw StateError('Missing chat');
      if (!ref.mounted) return;
      state = state.copyWith(
        composer: ComposerText(chat?.pendingPrompt ?? ''),
        recent: recent,
        chat: () => chat,
        isLoading: false,
      );
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(isLoading: false, loadFailed: true);
      }
    }
  }

  void startChat() {
    if (state.isBusy) return;
    state = CoachState(composer: ComposerText(''), recent: state.recent);
  }

  void suggest(String text) =>
      state = state.copyWith(composer: ComposerText(text));

  Future<void> send(String text) async {
    final prompt = text.trim();
    if (state.isBusy || state.loadFailed || prompt.isEmpty) return;
    final limit = ref.read(coachMessageLimitProvider);
    if (prompt.length > limit) {
      state = state.copyWith(
        error: () => 'Shorten your message to $limit characters.',
      );
      return;
    }
    final intendedContext = ref.read(coachContextProvider);
    final current = state.chat;
    final id = current?.info.id ?? newLocalId();
    final title =
        current?.info.title ??
        String.fromCharCodes(
          prompt.replaceAll(RegExp(r'\s+'), ' ').runes.take(64),
        );
    final pending = CoachChat(
      CoachChatInfo(id, title, DateTime.now()),
      exchanges: current?.exchanges ?? const [],
      pendingPrompt: prompt,
    );
    final repository = ref.read(coachRepositoryProvider);
    final ai = ref.read(aiServiceProvider);
    state = state.copyWith(
      composer: ComposerText(''),
      sending: () => prompt,
      error: () => null,
    );
    try {
      await repository.saveCoachChat(pending);
      if (ref.mounted) _remember(pending);
      // Sharing may have been turned off while the draft was being saved.
      final context =
          ref.mounted && ref.read(coachContextProvider) == intendedContext
          ? intendedContext
          : '';
      final usesProfile = context.isNotEmpty;
      final reply = await ai.coach([
        ...pending.requestHistory(usesProfile: usesProfile),
        (fromUser: true, text: '$prompt$context'),
      ]);
      final completed = CoachChat(
        CoachChatInfo(id, title, DateTime.now()),
        exchanges: [
          ...pending.exchanges,
          (prompt: prompt, reply: reply, usedProfile: usesProfile),
        ],
      );
      await repository.saveCoachChat(completed);
      if (ref.mounted) _remember(completed);
    } on AiUnavailable catch (error) {
      _keepDraft(prompt, error.message);
    } catch (_) {
      _keepDraft(prompt, 'Could not finish this message. Try again.');
    }
    if (ref.mounted) state = state.copyWith(sending: () => null);
  }

  void _remember(CoachChat chat) => state = state.copyWith(
    chat: () => chat,
    recent: [
      chat.info,
      ...state.recent.where((info) => info.id != chat.info.id),
    ],
  );

  void _keepDraft(String prompt, String error) {
    if (!ref.mounted) return;
    state = state.copyWith(composer: ComposerText(prompt), error: () => error);
  }

  Future<void> deleteChat(String id) async {
    if (state.isBusy) return;
    state = state.copyWith(isLoading: true);
    try {
      await ref.read(coachRepositoryProvider).deleteCoachChat(id);
      if (!ref.mounted) return;
      final recent = state.recent.where((info) => info.id != id).toList();
      state = state.chat?.info.id == id
          ? CoachState(composer: ComposerText(''), recent: recent)
          : state.copyWith(recent: recent, isLoading: false);
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          error: () => 'Could not delete the chat. Try again.',
        );
      }
    }
  }
}

final coachViewModelProvider = NotifierProvider<CoachViewModel, CoachState>(
  CoachViewModel.new,
);
