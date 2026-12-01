import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application.dart';
import '../domain/models.dart';
import '../domain/ports.dart';
import 'coach_history.dart';
import 'theme.dart';

class CoachScreen extends ConsumerStatefulWidget {
  const CoachScreen({required this.profile, super.key});

  final Profile profile;

  @override
  ConsumerState<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends ConsumerState<CoachScreen> {
  final _composer = TextEditingController();
  List<CoachChatInfo> _recent = [];
  CoachChat? _chat;
  String? _sending;
  String? _error;
  bool _loading = true;
  bool _loadFailed = false;

  String get _profileContext {
    final profile = widget.profile;
    if (!profile.shareProfileWithCoach) return '';
    final target = profile.calorieTarget;
    return '$coachProfileContextHeading\nGoal: ${profile.goal}'
        '\nActivity level: ${profile.activity}'
        '\nFood preference: ${profile.foodPreference}'
        '${target == null ? '' : '\nUser-selected calorie target: $target kcal/day'}';
  }

  int get _messageLimit => 1000 - _profileContext.length;
  bool get _busy => _loading || _sending != null;

  @override
  void initState() {
    super.initState();
    unawaited(_loadChat());
  }

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<void> _loadChat({String? id}) async {
    setState(() {
      _loading = true;
      _loadFailed = false;
      _error = null;
    });
    try {
      final repository = ref.read(repositoryProvider);
      final recent = await repository.listCoachChats();
      final selected = id ?? (recent.isEmpty ? null : recent.first.id);
      final chat = selected == null
          ? null
          : await repository.loadCoachChat(selected);
      if (!mounted) return;
      if (selected != null && chat == null) throw StateError('Missing chat');
      _setDraft(chat?.pendingPrompt ?? '');
      setState(() {
        _recent = recent;
        _chat = chat;
      });
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startChat() {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    _composer.clear();
    setState(() {
      _chat = null;
      _error = null;
      _loadFailed = false;
    });
  }

  void _setDraft(String text) {
    _composer.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _remember(CoachChat chat) {
    _chat = chat;
    _recent = [chat.info, ..._recent.where((info) => info.id != chat.info.id)];
  }

  Future<void> _send() async {
    final prompt = _composer.text.trim();
    if (_busy || _loadFailed || prompt.isEmpty) return;
    if (prompt.length > _messageLimit) {
      setState(
        () => _error = 'Shorten your message to $_messageLimit characters.',
      );
      return;
    }
    final intendedContext = _profileContext;
    final recent = _chat;
    final title =
        recent?.info.title ??
        String.fromCharCodes(
          prompt.replaceAll(RegExp(r'\s+'), ' ').runes.take(64),
        );
    final id = recent?.info.id ?? newLocalId();
    final pending = CoachChat(
      CoachChatInfo(id, title, DateTime.now()),
      exchanges: recent?.exchanges ?? const [],
      pendingPrompt: prompt,
    );
    final repository = ref.read(repositoryProvider);
    final ai = ref.read(aiProvider);
    FocusScope.of(context).unfocus();
    _composer.clear();
    setState(() {
      _sending = prompt;
      _error = null;
    });
    try {
      await repository.saveCoachChat(pending);
      if (mounted) setState(() => _remember(pending));
      final contextText = mounted && _profileContext == intendedContext
          ? intendedContext
          : '';
      final usesProfile = contextText.isNotEmpty;
      final reply = await ai.coach([
        ...pending.requestHistory(usesProfile: usesProfile),
        (fromUser: true, text: '$prompt$contextText'),
      ]);
      final completed = CoachChat(
        CoachChatInfo(id, title, DateTime.now()),
        exchanges: [
          ...pending.exchanges,
          (prompt: prompt, reply: reply, usedProfile: usesProfile),
        ],
      );
      await repository.saveCoachChat(completed);
      if (mounted) setState(() => _remember(completed));
    } on AiUnavailable catch (error) {
      if (mounted) _retainDraft(prompt, error.message);
    } catch (_) {
      if (mounted) {
        _retainDraft(prompt, 'Could not finish this message. Try again.');
      }
    } finally {
      if (mounted) setState(() => _sending = null);
    }
  }

  void _retainDraft(String prompt, String error) {
    _setDraft(prompt);
    setState(() => _error = error);
  }

  Future<void> _showHistory() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final choice = await showModalBottomSheet<CoachHistoryChoice>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: false,
      constraints: const BoxConstraints(maxWidth: 600),
      backgroundColor: wellnessIndigo,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (_) =>
          CoachHistorySheet(chats: _recent, selectedId: _chat?.info.id),
    );
    if (!mounted || choice == null) return;
    switch (choice.action) {
      case CoachHistoryAction.open:
        if (choice.id != _chat?.info.id) await _loadChat(id: choice.id);
      case CoachHistoryAction.start:
        _startChat();
      case CoachHistoryAction.delete:
        await _deleteChat(choice.id!);
    }
  }

  Future<void> _deleteChat(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this chat?'),
        content: const Text('This removes the conversation from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _loading = true);
    try {
      await ref.read(repositoryProvider).deleteCoachChat(id);
      if (!mounted) return;
      setState(() {
        _recent = _recent.where((info) => info.id != id).toList();
        if (_chat?.info.id == id) {
          _chat = null;
          _error = null;
          _composer.clear();
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not delete the chat. Try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = ref.watch(aiProvider).usesFixtures;
    final subtitle = demo
        ? 'Preview replies'
        : _chat?.info.title ??
              (widget.profile.shareProfileWithCoach
                  ? 'Uses your saved profile'
                  : 'New conversation');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WellnessHero(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            child: Row(
              children: [
                WellnessIconButton(
                  tooltip: 'Chat history',
                  onPressed: _busy ? null : _showHistory,
                  icon: Icons.history_rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Coach',
                        style: Theme.of(
                          context,
                        ).textTheme.titleLarge?.copyWith(color: Colors.white),
                      ),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: heroSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                WellnessIconButton(
                  tooltip: 'New chat',
                  onPressed: _busy ? null : _startChat,
                  icon: Icons.add_rounded,
                  emphasized: true,
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: WellnessPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _loadFailed
                      ? Center(
                          child: FilledButton.tonalIcon(
                            onPressed: _loadChat,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Retry loading chats'),
                          ),
                        )
                      : _transcript(),
                ),
                if (_error != null ||
                    (_chat?.pendingPrompt != null && _sending == null))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Text(
                      _error ?? 'Your last message is ready to resend.',
                      style: TextStyle(
                        color: _error == null
                            ? plum
                            : Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: line)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _composer,
                            readOnly: _busy || _loadFailed,
                            minLines: 1,
                            maxLines: 3,
                            maxLength: _messageLimit,
                            decoration: const InputDecoration(
                              hintText: 'Ask the Coach',
                              counterText: '',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: _busy || _loadFailed ? null : _send,
                          tooltip: 'Send message',
                          icon: const Icon(Icons.arrow_upward_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _transcript() {
    final exchanges = _chat?.exchanges ?? const <CoachExchange>[];
    final sending = _sending;
    if (exchanges.isEmpty && sending == null && _chat?.pendingPrompt == null) {
      return CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const TraitIcon(Icons.auto_awesome_rounded),
                  const SizedBox(height: 14),
                  Text(
                    'What would you like help with?',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Plan a meal or find a workout that fits your day.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: plum),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.restaurant_outlined, size: 18),
                        label: const Text('Nutrition'),
                        onPressed: () => _setDraft(
                          'Suggest a simple lunch with rice and vegetables.',
                        ),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(
                          Icons.fitness_center_rounded,
                          size: 18,
                        ),
                        label: const Text('Workout'),
                        onPressed: () => _setDraft(
                          'Give me an easy workout I can do at home.',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    final leading = sending == null ? 0 : 2;
    return ListView.builder(
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: exchanges.length * 2 + leading,
      itemBuilder: (context, index) {
        if (sending != null && index == 0) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Thinking…', style: TextStyle(color: plum)),
          );
        }
        if (sending != null && index == 1) {
          return _Bubble(text: sending, fromUser: true);
        }
        final offset = index - leading;
        final exchange = exchanges[exchanges.length - 1 - offset ~/ 2];
        final fromUser = offset.isOdd;
        return _Bubble(
          text: fromUser ? exchange.prompt : exchange.reply,
          fromUser: fromUser,
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.fromUser});

  final String text;
  final bool fromUser;

  @override
  Widget build(BuildContext context) => Align(
    alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 520),
      margin: EdgeInsets.only(
        bottom: 10,
        left: fromUser ? 36 : 0,
        right: fromUser ? 0 : 28,
      ),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: fromUser ? softLilac : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!fromUser)
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Text(
                'Coach',
                style: TextStyle(color: lilac, fontWeight: FontWeight.w700),
              ),
            ),
          SelectableText(text),
        ],
      ),
    ),
  );
}
