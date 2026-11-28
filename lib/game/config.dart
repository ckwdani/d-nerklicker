/// Zentrale Spielwerte. Spätere Upgrades verändern nur diese Werte,
/// die Spiellogik liest ausschließlich aus [GameConfig].
library;

import 'dart:math' as math;

class GameConfig {
  const GameConfig({
    this.cols = 96,
    this.rows = 48,
    this.rotSpeed = math.pi * 2 / 12,
    this.cookRate = 0.02,
    this.cutHalfWidth = 2,
    this.minCutFrac = 0.35,
    this.minDone = 0.55,
    this.yieldPerCut = 1,
    this.basePrice = 3,
    this.pricePerSatisfaction = 0.0225,
    this.maxSatisfaction = 200,
    this.saleInterval = 2,
    this.saleSpeedPerSatisfaction = 0.035,
    this.shortCutPenalty = 1,
    this.satisfactionBonus = 0,
    this.satisfactionGain = 1,
    this.wearPerFullCut = 0.012,
    this.newSpitCost = 120,
    this.rawPenalty = 2,
    this.lengthBonus = 1.2,
    this.wellDoneBonus = 0.3,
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

  /// Mindestbräunung eines einzelnen Fleischstücks, damit es zählt (0..1).
  final double minDone;

  /// Dürüm pro gültigem Schnitt.
  final int yieldPerCut;

  // ---------- Economy ----------

  /// Preis eines Dürüm in Euro bei 0 Kundenzufriedenheit.
  /// Der Erlös hängt nur an der aktuellen Zufriedenheit, siehe
  /// [GameState.salePrice]. Schnitt und Rohheit wirken nur auf die
  /// Zufriedenheit, nie direkt auf den Preis.
  final double basePrice;

  /// So viel Euro mehr bringt jeder Punkt Kundenzufriedenheit.
  /// Die Zufriedenheit ist eine offene Zahl, der Preis steigt also immer
  /// weiter mit ihr (Standard: 3 € + 200 × 0,0225 € = 7,50 € bei 200).
  final double pricePerSatisfaction;

  /// Obergrenze, bis zu der Schnitte die Zufriedenheit treiben können.
  /// Am Anfang 200; Upgrades heben die Grenze an.
  final double maxSatisfaction;

  /// Sekunden bis zum nächsten Verkauf bei 0 Zufriedenheit. Fertige Dürüm
  /// warten auf der Theke, bis ein Kunde kommt.
  final double saleInterval;

  /// Wie stark Zufriedenheit den Verkauf beschleunigt:
  /// Abstand = saleInterval / (1 + Zufriedenheit × Wert).
  /// Standard: 0 → 2 s, 200 → 0,25 s (4 pro Sekunde).
  final double saleSpeedPerSatisfaction;

  /// Zufriedenheitsverlust für einen zu kurzen Schnitt („Länger ziehen!“).
  final double shortCutPenalty;

  /// Feste Zufriedenheit, die Upgrades dazugeben (z. B. bessere Soße +30).
  /// Kommt oben auf die verdiente Zufriedenheit, auch über die Grenze.
  final double satisfactionBonus;

  /// Faktor für positive Zufriedenheitsänderungen (Upgrades: z. B. 1,5).
  final double satisfactionGain;

  /// So viel vom Spieß (0..1) verbraucht ein Schnitt über die ganze Höhe.
  /// Kürzere Schnitte verbrauchen anteilig weniger.
  final double wearPerFullCut;

  /// Preis für einen neuen Spieß in Euro.
  final double newSpitCost;

  /// Zufriedenheitsverlust für einen zu rohen Dürüm (Punkte,
  /// wird bei sehr rohem Fleisch bis zu doppelt so hoch).
  final double rawPenalty;

  /// Zufriedenheitsgewinn für einen Schnitt über die ganze Höhe
  /// (Punkte; kurze Schnitte geben einen Abzug).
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
    double? pricePerSatisfaction,
    double? maxSatisfaction,
    double? saleInterval,
    double? saleSpeedPerSatisfaction,
    double? shortCutPenalty,
    double? satisfactionBonus,
    double? satisfactionGain,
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
      pricePerSatisfaction: pricePerSatisfaction ?? this.pricePerSatisfaction,
      maxSatisfaction: maxSatisfaction ?? this.maxSatisfaction,
      saleInterval: saleInterval ?? this.saleInterval,
      saleSpeedPerSatisfaction:
          saleSpeedPerSatisfaction ?? this.saleSpeedPerSatisfaction,
      shortCutPenalty: shortCutPenalty ?? this.shortCutPenalty,
      satisfactionBonus: satisfactionBonus ?? this.satisfactionBonus,
      satisfactionGain: satisfactionGain ?? this.satisfactionGain,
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
/// Upgrade(
///   id: 'sosse',
///   name: 'Hausgemachte Knoblauchsoße',
///   cost: 80,
///   apply: (c) => c.copyWith(satisfactionBonus: c.satisfactionBonus + 30),
/// ),
/// Upgrade(
///   id: 'theke',
///   name: 'Saubere Theke',
///   cost: 150,
///   apply: (c) => c.copyWith(maxSatisfaction: c.maxSatisfaction + 100),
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
