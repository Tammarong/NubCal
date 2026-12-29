import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/dependencies.dart';
import '../../../domain/models/coach.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/wellness.dart';
import '../view_models/coach_view_model.dart';
import 'coach_history.dart';

class CoachScreen extends ConsumerStatefulWidget {
  const CoachScreen({super.key});

  @override
  ConsumerState<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends ConsumerState<CoachScreen> {
  late final _composer = TextEditingController(
    text: ref.read(coachViewModelProvider).composer.text,
  );

  CoachViewModel get _viewModel => ref.read(coachViewModelProvider.notifier);

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  void _startChat() {
    FocusScope.of(context).unfocus();
    _viewModel.startChat();
  }

  void _send() {
    FocusScope.of(context).unfocus();
    unawaited(_viewModel.send(_composer.text));
  }

  Future<void> _showHistory(CoachState state) async {
    FocusScope.of(context).unfocus();
    final selectedId = state.chat?.info.id;
    final choice = await showModalBottomSheet<CoachHistoryChoice>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: false,
      constraints: const BoxConstraints(maxWidth: 600),
      backgroundColor: skyTop,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (_) =>
          CoachHistorySheet(chats: state.recent, selectedId: selectedId),
    );
    if (!mounted || choice == null) return;
    switch (choice.action) {
      case CoachHistoryAction.open:
        if (choice.id != selectedId) await _viewModel.openChat(choice.id);
      case CoachHistoryAction.start:
        _startChat();
      case CoachHistoryAction.delete:
        await _confirmDelete(choice.id!);
    }
  }

  Future<void> _confirmDelete(String id) async {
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
    if (mounted && confirmed == true) await _viewModel.deleteChat(id);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(coachViewModelProvider.select((state) => state.composer), (
      _,
      next,
    ) {
      _composer.value = TextEditingValue(
        text: next.text,
        selection: TextSelection.collapsed(offset: next.text.length),
      );
    });
    final state = ref.watch(coachViewModelProvider);
    final demo = ref.watch(aiServiceProvider).usesFixtures;
    final canSend = !state.isBusy && !state.loadFailed;
    final subtitle = demo
        ? 'Preview replies'
        : state.chat?.info.title ??
              (ref.watch(coachContextProvider).isNotEmpty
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
                  onPressed: state.isBusy ? null : () => _showHistory(state),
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
                        style: const TextStyle(color: skyText),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                WellnessIconButton(
                  tooltip: 'New chat',
                  onPressed: state.isBusy ? null : _startChat,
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
                  child: state.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : state.loadFailed
                      ? Center(
                          child: FilledButton.tonalIcon(
                            onPressed: _viewModel.openChat,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Retry loading chats'),
                          ),
                        )
                      : _transcript(state),
                ),
                if (state.error != null || state.hasUnsentMessage)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Text(
                      state.error ?? 'Your last message is ready to resend.',
                      style: TextStyle(
                        color: state.error == null
                            ? slate
                            : Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: hairline)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      10,
                      16,
                      12 + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _composer,
                            readOnly: !canSend,
                            minLines: 1,
                            maxLines: 3,
                            maxLength: ref.watch(coachMessageLimitProvider),
                            decoration: const InputDecoration(
                              fillColor: fog,
                              hintText: 'Ask the Coach',
                              counterText: '',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: ink,
                            minimumSize: const Size.square(52),
                          ),
                          onPressed: canSend ? _send : null,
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

  Widget _transcript(CoachState state) {
    final exchanges = state.chat?.exchanges ?? const <CoachExchange>[];
    final sending = state.sending;
    if (exchanges.isEmpty &&
        sending == null &&
        state.chat?.pendingPrompt == null) {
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
                  const TraitIcon(Icons.auto_awesome_rounded, background: fog),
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
                    style: TextStyle(color: slate),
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
                        onPressed: () => _viewModel.suggest(
                          'Suggest a simple lunch with rice and vegetables.',
                        ),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(
                          Icons.fitness_center_rounded,
                          size: 18,
                        ),
                        label: const Text('Workout'),
                        onPressed: () => _viewModel.suggest(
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
            child: Text('Thinking…', style: TextStyle(color: slate)),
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
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
      decoration: BoxDecoration(
        color: fromUser ? aqua : fog,
        borderRadius: BorderRadius.circular(24),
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
                style: TextStyle(color: accent, fontWeight: FontWeight.w700),
              ),
            ),
          SelectableText(text, style: serifText.copyWith(fontSize: 16)),
        ],
      ),
    ),
  );
}
