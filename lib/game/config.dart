/// Zentrale Spielwerte. Spätere Upgrades verändern nur diese Werte,
/// die Spiellogik liest ausschließlich aus [GameConfig].
library;

import 'dart:math' as math;

class GameConfig {
  const GameConfig({
    this.cols = 96,
    this.rows = 48,
    this.rotSpeed = math.pi * 2 / 12,
    this.cookRate = 0.2,
    this.cutHalfWidth = 2,
    this.minCutFrac = 0.35,
    this.minDone = 0.55,
    this.yieldPerCut = 1,
    this.basePrice = 6.5,
    this.wearPerFullCut = 0.012,
    this.newSpitCost = 120,
    this.rawPenalty = 8,
    this.lengthBonus = 6,
    this.wellDoneBonus = 1,
  });

  /// Segmente rund um den Spieß.
  final int cols;

  /// Segmente in der Höhe.
  final int rows;

  /// Drehgeschwindigkeit in rad/s (Standard: eine Umdrehung in 12 s).
  final double rotSpeed;

  /// Bratgeschwindigkeit an der Grillseite (Garfortschritt pro Sekunde).
  final double cookRate;

  /// Messerbreite: Segmente links und rechts vom Treffer.
  final int cutHalfWidth;

  /// So viel der Spießhöhe muss ein Schnitt mindestens abdecken (0..1).
  final double minCutFrac;

  /// So durch muss das geschnittene Fleisch im Mittel sein (0..1).
  final double minDone;

  /// Dürüm pro gültigem Schnitt.
  final int yieldPerCut;

  // ---------- Economy ----------

  /// Grundpreis eines Dürüm in Euro. Der echte Erlös hängt an Portion und
  /// Kundenzufriedenheit, siehe [GameState.salePrice].
  final double basePrice;

  /// So viel vom Spieß (0..1) verbraucht ein Schnitt über die ganze Höhe.
  /// Kürzere Schnitte verbrauchen anteilig weniger.
  final double wearPerFullCut;

  /// Preis für einen neuen Spieß in Euro.
  final double newSpitCost;

  /// Zufriedenheitsverlust für einen zu rohen Dürüm (Prozentpunkte,
  /// wird bei sehr rohem Fleisch bis zu doppelt so hoch).
  final double rawPenalty;

  /// Zufriedenheitsgewinn für einen Schnitt über die ganze Höhe
  /// (Prozentpunkte; kurze Schnitte geben einen Abzug).
  final double lengthBonus;

  /// Extra-Zufriedenheit für richtig durchgebratenes Fleisch.
  final double wellDoneBonus;

  GameConfig copyWith({
    int? cols,
    int? rows,
    double? rotSpeed,
    double? cookRate,
    int? cutHalfWidth,
    double? minCutFrac,
    double? minDone,
    int? yieldPerCut,
    double? basePrice,
    double? wearPerFullCut,
    double? newSpitCost,
    double? rawPenalty,
    double? lengthBonus,
    double? wellDoneBonus,
  }) {
    return GameConfig(
      cols: cols ?? this.cols,
      rows: rows ?? this.rows,
      rotSpeed: rotSpeed ?? this.rotSpeed,
      cookRate: cookRate ?? this.cookRate,
      cutHalfWidth: cutHalfWidth ?? this.cutHalfWidth,
      minCutFrac: minCutFrac ?? this.minCutFrac,
      minDone: minDone ?? this.minDone,
      yieldPerCut: yieldPerCut ?? this.yieldPerCut,
      basePrice: basePrice ?? this.basePrice,
      wearPerFullCut: wearPerFullCut ?? this.wearPerFullCut,
      newSpitCost: newSpitCost ?? this.newSpitCost,
      rawPenalty: rawPenalty ?? this.rawPenalty,
      lengthBonus: lengthBonus ?? this.lengthBonus,
      wellDoneBonus: wellDoneBonus ?? this.wellDoneBonus,
    );
  }
}

/// Ein Upgrade verändert die Basiswerte.
class Upgrade {
  const Upgrade({
    required this.id,
    required this.name,
    required this.cost,
    required this.apply,
  });

  final String id;
  final String name;
  final int cost;
  final GameConfig Function(GameConfig c) apply;
}

/// Hier kommen später die Upgrades rein, zum Beispiel:
///
/// ```dart
/// Upgrade(
///   id: 'grill2',
///   name: 'Stärkerer Grill',
///   cost: 50,
///   apply: (c) => c.copyWith(cookRate: c.cookRate * 1.5),
/// ),
/// ```
///
/// Hinweis: `cols` und `rows` legen das Fleischraster fest. Ändert ein
/// Upgrade sie, wird der Spieß neu aufgebaut (siehe [GameState.applyConfig]).
final List<Upgrade> upgrades = [];

const GameConfig baseConfig = GameConfig();

/// Baut die aktuelle Konfiguration aus Basiswerten und gekauften Upgrades.
GameConfig buildConfig(Set<String> owned) {
  var c = baseConfig;
  for (final u in upgrades) {
    if (owned.contains(u.id)) c = u.apply(c);
  }
  return c;
}
