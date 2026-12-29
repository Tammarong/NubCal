DateTime dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

String dayKey(DateTime date) =>
    dayOnly(date).toIso8601String().split('T').first;

List<DateTime> weekEnding(DateTime lastDay) =>
    List.generate(7, (index) => addDays(lastDay, index - 6));
