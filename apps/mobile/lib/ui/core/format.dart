import 'package:flutter/material.dart';

String formatNumber(BuildContext context, int number) =>
    MaterialLocalizations.of(context).formatDecimal(number);
