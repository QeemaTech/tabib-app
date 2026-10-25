/// Formats [date] as `yyyy-MM-dd` using ASCII digits.
///
/// [DateFormat] follows the active locale, so Arabic turns `2026-10-25` into
/// Eastern Arabic digits that API date validators reject.
String formatApiDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
