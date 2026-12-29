import 'package:flutter/material.dart';

import '../../../domain/models/coach.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/wellness.dart';

enum CoachHistoryAction { open, start, delete }

typedef CoachHistoryChoice = ({CoachHistoryAction action, String? id});

class CoachHistorySheet extends StatefulWidget {
  const CoachHistorySheet({
    required this.chats,
    required this.selectedId,
    super.key,
  });

  final List<CoachChatInfo> chats;
  final String? selectedId;

  @override
  State<CoachHistorySheet> createState() => _CoachHistorySheetState();
}

class _CoachHistorySheetState extends State<CoachHistorySheet> {
  String _query = '';

  void _choose(CoachHistoryAction action, [String? id]) =>
      Navigator.pop(context, (action: action, id: id));

  @override
  Widget build(BuildContext context) {
    final chats = widget.chats
        .where((chat) => chat.title.toLowerCase().contains(_query))
        .toList();
    final localizations = MaterialLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: .82,
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WellnessHero(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                  child: Column(
                    children: [
                      Container(
                        height: 4,
                        width: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xA6EDE5FF),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Chat history',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: heroSecondary,
                              foregroundColor: wellnessIndigo,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                            onPressed: () => _choose(CoachHistoryAction.start),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('New chat'),
                          ),
                        ],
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
                      if (widget.chats.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                          child: TextField(
                            onChanged: (value) => setState(
                              () => _query = value.trim().toLowerCase(),
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Search conversations',
                              prefixIcon: Icon(Icons.search_rounded),
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                      Expanded(
                        child: chats.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    widget.chats.isEmpty
                                        ? 'Your conversations will appear here.'
                                        : 'No conversations match your search.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: plum),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  0,
                                  20,
                                  16,
                                ),
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                itemCount: chats.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final chat = chats[index];
                                  return Material(
                                    color: widget.selectedId == chat.id
                                        ? softLilac
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                    clipBehavior: Clip.antiAlias,
                                    child: ListTile(
                                      leading: const Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        color: lilac,
                                      ),
                                      title: Text(
                                        chat.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      subtitle: Text(
                                        localizations.formatShortDate(
                                          chat.updatedAt,
                                        ),
                                      ),
                                      selected: widget.selectedId == chat.id,
                                      selectedColor: ink,
                                      onTap: () => _choose(
                                        CoachHistoryAction.open,
                                        chat.id,
                                      ),
                                      trailing:
                                          PopupMenuButton<CoachHistoryAction>(
                                            tooltip: 'Conversation options',
                                            onSelected: (action) =>
                                                _choose(action, chat.id),
                                            itemBuilder: (_) => const [
                                              PopupMenuItem(
                                                value:
                                                    CoachHistoryAction.delete,
                                                child: Text('Delete chat'),
                                              ),
                                            ],
                                          ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
