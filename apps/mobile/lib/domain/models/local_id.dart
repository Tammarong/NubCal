import 'dart:math';

String newLocalId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 31)}';
