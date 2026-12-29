import 'dart:math';

/// A unique ID that starts with the time it was made.
String newLocalId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 31)}';

/// When [id] was made, or null if it did not come from [newLocalId].
DateTime? localIdTime(String id) {
  final micros = int.tryParse(id.split('-').first);
  return micros == null ? null : DateTime.fromMicrosecondsSinceEpoch(micros);
}
