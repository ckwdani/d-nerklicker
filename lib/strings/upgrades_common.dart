/// Zahl im deutschen Format mit [digits] Nachkommastellen.
String deNum(double v, int digits) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

/// Dauer als „45 s“, „3 min“ oder „2:24 min“.
String deDuration(double s) {
  final total = s.round();
  final m = total ~/ 60, sec = total % 60;
  if (m == 0) return '$sec s';
  if (sec == 0) return '$m min';
  return '$m:${sec.toString().padLeft(2, '0')} min';
}

abstract final class UpgradeText {
  static const String knifeName = 'Besseres Messer';
  static String perCut(int count) => '$count Dürüm pro Schnitt';
  static String nextLevel(String name) => 'Nächste Stufe: $name';
  static String satisfaction(int bonus, double gain) =>
      '+$bonus Zufriedenheit, ×${deNum(gain, 1)} pro Schnitt';
}
