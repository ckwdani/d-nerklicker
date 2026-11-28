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

  GameConfig copyWith({
    int? cols,
    int? rows,
    double? rotSpeed,
    double? cookRate,
    int? cutHalfWidth,
    double? minCutFrac,
    double? minDone,
    int? yieldPerCut,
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
