/// Formats integer cents as dollars, e.g. 527 -> "$5.27".
String dollars(int cents) => '\$${(cents / 100).toStringAsFixed(2)}';

/// Parses a cashier-typed dollar amount ("12", "12.5", "12.50",
/// "$12.50") into cents. Returns null when the text isn't a valid
/// non-negative amount with at most two decimal places.
int? parseCents(String text) {
  final cleaned = text.trim().replaceAll('\$', '').replaceAll(',', '');
  if (cleaned.isEmpty) return null;
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
  if (match == null) return null;
  final wholeDollars = int.parse(match.group(1)!);
  final centsPart = (match.group(2) ?? '').padRight(2, '0');
  return wholeDollars * 100 + (centsPart.isEmpty ? 0 : int.parse(centsPart));
}
