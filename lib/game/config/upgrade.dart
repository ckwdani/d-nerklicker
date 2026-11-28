import 'dart:math' as math;

import 'game_config.dart';

/// Ein Upgrade mit Stufen. Jede Stufe kostet mehr Geld und verändert die
/// Basiswerte etwas mehr. Ohne [maxLevel] sind die Stufen nach oben offen.
class Upgrade {
  const Upgrade({
    required this.id,
    required this.name,
    required this.description,
    required this.baseCost,
    required this.costGrowth,
    required this.apply,
    required this.effect,
    this.maxLevel,
    this.goldenLevel,
    this.nextHint,
    this.levelNames,
    this.parent,
  });

  final String id;
  final String name;

  /// Kurzbeschreibung für die Upgrade-Leiste.
  final String description;

  /// Preis für Stufe 1 in Euro. Jede weitere Stufe kostet [costGrowth]-mal
  /// so viel wie die vorige.
  final double baseCost;
  final double costGrowth;

  /// Wendet das Upgrade auf der angegebenen Stufe (ab 1) an.
  final GameConfig Function(GameConfig c, int level) apply;

  /// Kurzer Text für die Wirkung, z. B. „12,0 s pro Runde“.
  final String Function(GameConfig c) effect;

  /// Höchste Stufe, `null` = nach oben offen.
  final int? maxLevel;

  /// Besondere Stufe, die in der Leiste golden leuchtet, solange sie die
  /// nächste ist (z. B. Messer Stufe 6: schneidet in beide Richtungen).
  final int? goldenLevel;

  /// Optionaler Hinweis zur nächsten Stufe, z. B. „Nächste Zutat: Tomaten“.
  final String? Function(int nextLevel)? nextHint;

  /// Namen der Stufen, Index = Stufe (0 = noch nicht gekauft).
  /// Fehlt ein Name, zeigt die Leiste nur die Nummer.
  final List<String>? levelNames;

  /// Unter-Upgrade: erscheint im Aufklappmenü dieses Upgrades und ist erst
  /// kaufbar, wenn es gekauft ist.
  final String? parent;

  bool isMaxed(int level) => maxLevel != null && level >= maxLevel!;

  /// Name der Stufe [level] oder `null`.
  String? levelName(int level) {
    final n = levelNames;
    if (n == null || level < 0 || level >= n.length) return null;
    return n[level];
  }

  /// Hinweis zur nächsten Stufe: eigener Hinweis oder ihr Name.
  String? hintFor(int nextLevel) {
    final own = nextHint?.call(nextLevel);
    if (own != null) return own;
    final name = levelName(nextLevel);
    return name == null ? null : 'Nächste Stufe: $name';
  }

  /// Preis der nächsten Stufe, wenn gerade [level] gekauft ist.
  double nextCost(int level) =>
      (baseCost * math.pow(costGrowth, level) * 100).roundToDouble() / 100;
}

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
