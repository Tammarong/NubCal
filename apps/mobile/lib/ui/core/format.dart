import 'package:flutter/material.dart';

String formatNumber(BuildContext context, int number) =>
    MaterialLocalizations.of(context).formatDecimal(number);

const _months = [
  ...['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'],
  ...['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
];

/// For example, 26 Jan 2026.
String formatDay(DateTime day) =>
    '${day.day} ${_months[day.month - 1]} ${day.year}';

/// For example, 09:01.
String formatTime(DateTime time) =>
    '${'${time.hour}'.padLeft(2, '0')}:${'${time.minute}'.padLeft(2, '0')}';
