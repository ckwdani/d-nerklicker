import 'dart:math' as math;

import '../../strings/upgrades_common.dart';
import 'game_config.dart';

export '../../strings/upgrades_common.dart' show deNum, deDuration;

/// Wie der Preis eines Upgrades von Stufe zu Stufe wächst. `g` ist der
/// Wachstumswert des Upgrades ([Upgrade.costGrowth]), `l` die schon gekaufte
/// Stufe. Alle Funktionen liefern einen Faktor auf den Grundpreis und starten
/// bei Stufe 0 mit 1. Exponentiell, linear und quadratisch kosten auf Stufe 1
/// gleich viel (`g`-mal der Grundpreis), danach wachsen sie verschieden.
///
/// Austauschbar: einfach beim Upgrade [Upgrade.costFunction] setzen oder
/// [Upgrade.nextCost] eine Funktion mitgeben.
enum CostGrowth {
  /// g^l: jede Stufe kostet g-mal so viel wie die vorige (Standard).
  exponential,

  /// 1 + (g − 1)·l: jede Stufe kostet gleich viel mehr.
  linear,

  /// 1 + (g − 1)·l²: der Aufschlag wächst mit dem Quadrat der Stufe.
  quadratic,

  /// 1 + (g − 1)·ln(1 + l)·1,4427 (log₂): wird immer flacher.
  logarithmic;

  /// Faktor auf den Grundpreis bei Wachstumswert [g] und Stufe [level].
  double factor(double g, int level) {
    final l = math.max(0, level);
    return switch (this) {
      CostGrowth.exponential => math.pow(g, l).toDouble(),
      CostGrowth.linear => 1 + (g - 1) * l,
      CostGrowth.quadratic => 1 + (g - 1) * l * l,
      CostGrowth.logarithmic => 1 + (g - 1) * math.log(1 + l) / math.ln2,
    };
  }
}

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
    this.costFunction = CostGrowth.exponential,
  });

  final String id;
  final String name;

  /// Kurzbeschreibung für die Upgrade-Leiste.
  final String description;

  /// Preis für Stufe 1 in Euro. Jede weitere Stufe kostet [costGrowth]-mal
  /// so viel wie die vorige (bei [CostGrowth.exponential]).
  final double baseCost;
  final double costGrowth;

  /// Wie [costGrowth] wirkt, siehe [CostGrowth]. Standard: exponentiell.
  final CostGrowth costFunction;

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
    return name == null ? null : UpgradeText.nextLevel(name);
  }

  /// Preis der nächsten Stufe, wenn gerade [level] gekauft ist. Ohne
  /// [growth] gilt [costFunction] des Upgrades (Standard: exponentiell).
  double nextCost(int level, [CostGrowth? growth]) =>
      (baseCost * (growth ?? costFunction).factor(costGrowth, level) * 100)
          .roundToDouble() /
      100;
}
