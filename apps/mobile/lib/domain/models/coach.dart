typedef ChatTurn = ({bool fromUser, String text});

class CoachChatInfo {
  const CoachChatInfo(this.id, this.title, this.updatedAt);

  final String id;
  final String title;
  final DateTime updatedAt;
}

typedef CoachExchange = ({String prompt, String reply, bool usedProfile});

class CoachChat {
  const CoachChat(this.info, {this.exchanges = const [], this.pendingPrompt});

  final CoachChatInfo info;
  final List<CoachExchange> exchanges;
  final String? pendingPrompt;

  List<ChatTurn> requestHistory({required bool usesProfile}) {
    return [
      for (final exchange
          in exchanges.reversed
              .takeWhile((exchange) => exchange.usedProfile == usesProfile)
              .take(3)
              .toList()
              .reversed) ...[
        (fromUser: true, text: exchange.prompt),
        (fromUser: false, text: exchange.reply),
      ],
    ];
  }
}
