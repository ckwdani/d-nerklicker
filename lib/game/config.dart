/// Zentrale Spielwerte. Spätere Upgrades verändern nur diese Werte,
/// die Spiellogik liest ausschließlich aus [GameConfig].
library;

import 'dart:math' as math;

class GameConfig {
  const GameConfig({
    this.cols = 96,
    this.rows = 48,
    this.rotSpeed = math.pi * 2 / 12,
    this.cookRate = 0.08,
    this.cutHalfWidth = 2.0,
    this.minCutFrac = 0.35,
    this.minDone = 0.55,
    this.yieldPerCut = 1,
    this.basePrice = 3,
    this.pricePerSatisfaction = 0.0225,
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
    this.cutBothWays = false,
    this.ingredients = 0,
    this.reverseThreshold = 6,
    this.knifeWearShare = 0.5,
    this.knifeWidthPerLevel = 0.04,
    this.farmCount = 0,
    this.farmInterval = 180,
    this.farmSpeedPerLevel = 0.25,
    this.farmCapacity = 1,
    this.maxFarms = 12,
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
  /// Kann gebrochen sein: Der Nachkommaanteil ist die Chance, dass auch die
  /// nächste Spalte noch voll geschnitten wird.
  final double cutHalfWidth;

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
  /// Wird zur verdienten Zufriedenheit addiert.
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

  /// Schneidet das Messer auch beim Hochziehen (Messer-Stufe 6)?
  final bool cutBothWays;

  /// So viele Zutaten aus [ingredientNames] stehen auf dem Tresen.
  final int ingredients;

  // ---------- Messer ----------

  /// Ab so vielen Pixeln in die Gegenrichtung zählt eine Bewegung als
  /// Richtungswechsel. Dann endet der Schnitt und ein neuer beginnt.
  final double reverseThreshold;

  /// Besseres Messer nutzt den Spieß stärker ab, und zwar um diesen Anteil
  /// des Zusatzertrags: 0,5 = halb so viel. Beispiel: 2 statt 1 Dürüm pro
  /// Schnitt (+100 %) → +50 % Abnutzung.
  final double knifeWearShare;

  /// So viel breiter wird der Schnitt je Messer-Stufe (0,04 = +4 %).
  final double knifeWidthPerLevel;

  // ---------- Farms ----------

  /// Anzahl der Farms auf der Wiese (Farmland gibt die erste).
  final int farmCount;

  /// Sekunden, bis eine Farm einen Dönerspieß fertig hat (Standard: 3 min).
  final double farmInterval;

  /// Je Stufe „Bessere Farmen“ so viel schneller: Abstand =
  /// farmInterval / (1 + Stufe × Wert).
  final double farmSpeedPerLevel;

  /// So viele fertige Spieße hält eine Farm, bis man sie anklickt.
  final int farmCapacity;

  /// Höchstens so viele Farms passen auf die Wiese.
  final int maxFarms;

  GameConfig copyWith({
    int? cols,
    int? rows,
    double? rotSpeed,
    double? cookRate,
    double? cutHalfWidth,
    double? minCutFrac,
    double? minDone,
    int? yieldPerCut,
    double? basePrice,
    double? pricePerSatisfaction,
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
    bool? cutBothWays,
    int? ingredients,
    double? reverseThreshold,
    double? knifeWearShare,
    double? knifeWidthPerLevel,
    int? farmCount,
    double? farmInterval,
    double? farmSpeedPerLevel,
    int? farmCapacity,
    int? maxFarms,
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
      cutBothWays: cutBothWays ?? this.cutBothWays,
      ingredients: ingredients ?? this.ingredients,
      reverseThreshold: reverseThreshold ?? this.reverseThreshold,
      knifeWearShare: knifeWearShare ?? this.knifeWearShare,
      knifeWidthPerLevel: knifeWidthPerLevel ?? this.knifeWidthPerLevel,
      farmCount: farmCount ?? this.farmCount,
      farmInterval: farmInterval ?? this.farmInterval,
      farmSpeedPerLevel: farmSpeedPerLevel ?? this.farmSpeedPerLevel,
      farmCapacity: farmCapacity ?? this.farmCapacity,
      maxFarms: maxFarms ?? this.maxFarms,
    );
  }
}

/// Ein Upgrade mit Stufen. Jede Stufe kostet mehr Geld und verändert die
/// Basiswerte etwas mehr. Die Stufen sind nach oben offen.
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

  bool isMaxed(int level) => maxLevel != null && level >= maxLevel!;

  /// Preis der nächsten Stufe, wenn gerade [level] gekauft ist.
  double nextCost(int level) =>
      (baseCost * math.pow(costGrowth, level) * 100).roundToDouble() / 100;
}

String _de(double v, int digits) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

/// Ab dieser Stufe auf allen Start-Upgrades wird die nächste Upgrade-Stufe
/// freigeschaltet (siehe [tierTwoUpgrades]).
const int nextTierUnlockLevel = 5;

/// Die Start-Upgrades. Weitere kommen dazu, sobald alle Start-Upgrades auf
/// [nextTierUnlockLevel] sind (siehe [nextTierUnlocked]).
///
/// Hinweis: `cols` und `rows` legen das Fleischraster fest. Ändert ein
/// Upgrade sie, wird der Spieß neu aufgebaut (siehe [GameState.applyConfig]).
final List<Upgrade> upgrades = [
  Upgrade(
    id: 'drehung',
    name: 'Schnellere Drehung',
    description: 'Der Spieß dreht sich schneller.',
    baseCost: 15,
    costGrowth: 2.2,
    // +20 % Drehgeschwindigkeit je Stufe: 12 s → 6 s pro Runde auf Stufe 5.
    apply: (c, l) => c.copyWith(rotSpeed: c.rotSpeed * (1 + 0.2 * l)),
    effect: (c) => '${_de(math.pi * 2 / c.rotSpeed, 1)} s pro Runde',
  ),
  Upgrade(
    id: 'heizung',
    name: 'Besseres Heating',
    description: 'Der Grill brät das Fleisch schneller durch.',
    baseCost: 20,
    costGrowth: 2.2,
    // +30 % Bratgeschwindigkeit je Stufe: 2,5× auf Stufe 5.
    apply: (c, l) => c.copyWith(cookRate: c.cookRate * (1 + 0.3 * l)),
    effect: (c) => '${_de(c.cookRate / baseConfig.cookRate, 1)}× Hitze',
  ),
  Upgrade(
    id: 'messer',
    name: 'Besserer Cutter',
    description: 'Ein Schnitt ergibt mehr Dürüm.',
    baseCost: 25,
    costGrowth: 2.3,
    // +1 Dürüm pro Schnitt je Stufe. Ausnahme Stufe 6 ([messerBothWaysLevel]):
    // die schaltet das Schneiden in beide Richtungen frei statt +1.
    // Dazu wird der Schnitt je Stufe [GameConfig.knifeWidthPerLevel]
    // breiter, und der Spieß nutzt sich um [GameConfig.knifeWearShare] des
    // Zusatzertrags stärker ab.
    apply: (c, l) {
      final y = c.yieldPerCut + l - (l >= messerBothWaysLevel ? 1 : 0);
      final extra = (y - c.yieldPerCut) / c.yieldPerCut;
      return c.copyWith(
        yieldPerCut: y,
        cutBothWays: l >= messerBothWaysLevel,
        cutHalfWidth: c.cutHalfWidth * (1 + c.knifeWidthPerLevel * l),
        wearPerFullCut: c.wearPerFullCut * (1 + c.knifeWearShare * extra),
      );
    },
    effect: (c) =>
        '${c.yieldPerCut} Dürüm pro Schnitt'
        '${c.cutBothWays ? ', hoch und runter' : ''}',
    goldenLevel: messerBothWaysLevel,
    nextHint: (l) => l == messerBothWaysLevel
        ? 'Goldene Stufe: Das Messer schneidet in beide Richtungen.'
        : null,
  ),
];

/// Ab dieser Messer-Stufe schneidet das Messer auch beim Hochziehen.
const int messerBothWaysLevel = 6;

/// Zutaten in der Reihenfolge, in der sie auf dem Tresen auftauchen.
const List<String> ingredientNames = [
  'Salat',
  'Tomaten',
  'Gurken',
  'Knoblauchsauce',
  'Scharfe Sauce',
  'Kräutersauce',
];

/// Fester Zufriedenheitsbonus je Zutaten-Stufe.
const double ingredientSatisfaction = 10;

/// Zusätzlicher Faktor je Zutaten-Stufe auf die Zufriedenheit, die ein
/// Schnitt bringt (0,1 = +10 % je Stufe, also ×1,6 bei allen 6 Zutaten).
const double ingredientGainPerLevel = 0.1;

/// Upgrades, die freigeschaltet werden, wenn alle Start-Upgrades auf
/// [nextTierUnlockLevel] sind.
final List<Upgrade> tierTwoUpgrades = [
  Upgrade(
    id: 'zutaten',
    name: 'Bessere Zutaten',
    description:
        'Frische Zutaten auf dem Tresen machen die Kunden zufriedener.',
    baseCost: 400,
    costGrowth: 1.8,
    maxLevel: ingredientNames.length,
    apply: (c, l) => c.copyWith(
      ingredients: l,
      satisfactionBonus: c.satisfactionBonus + ingredientSatisfaction * l,
      satisfactionGain: c.satisfactionGain * (1 + ingredientGainPerLevel * l),
    ),
    effect: (c) =>
        '+${c.ingredients * ingredientSatisfaction.round()} Zufriedenheit, '
        '×${_de(1 + ingredientGainPerLevel * c.ingredients, 1)} pro Schnitt',
    nextHint: (l) => l <= ingredientNames.length
        ? 'Nächste Zutat: ${ingredientNames[l - 1]}'
        : null,
  ),
  Upgrade(
    id: 'farmland',
    name: 'Farmland',
    description:
        'Eine Wiese mit der ersten Farm. Über den Farms-Knopf links oben '
        'erreichbar, dort wachsen Dönerspieße.',
    baseCost: farmlandCost,
    costGrowth: 1,
    maxLevel: 1,
    apply: (c, l) => c.copyWith(farmCount: c.farmCount + 1),
    effect: (c) => c.farmCount > 0 ? 'Wiese gekauft' : 'Keine Wiese',
  ),
];

/// Preis für Farmland in Euro.
const double farmlandCost = 1500;

/// Upgrades auf der Wiese. Sie erscheinen nur dort, und erst nach Farmland.
final List<Upgrade> farmUpgrades = [
  Upgrade(
    id: 'farm',
    name: 'Weitere Farm',
    description: 'Noch eine Farm auf der Wiese.',
    baseCost: 500,
    costGrowth: 1.6,
    maxLevel: baseConfig.maxFarms - 1,
    apply: (c, l) => c.copyWith(farmCount: c.farmCount + l),
    effect: (c) => '${c.farmCount} ${c.farmCount == 1 ? 'Farm' : 'Farms'}',
  ),
  Upgrade(
    id: 'farmbesser',
    name: 'Bessere Farmen',
    description: 'Alle Farms liefern ihre Spieße schneller.',
    baseCost: 300,
    costGrowth: 2,
    apply: (c, l) => c.copyWith(
      farmInterval: c.farmInterval / (1 + c.farmSpeedPerLevel * l),
    ),
    effect: (c) => '1 Spieß pro ${_duration(c.farmInterval)}',
  ),
];

String _duration(double s) {
  final total = s.round();
  final m = total ~/ 60, sec = total % 60;
  if (m == 0) return '$sec s';
  if (sec == 0) return '$m min';
  return '$m:${sec.toString().padLeft(2, '0')} min';
}

/// Alle Upgrades, Start-Upgrades zuerst.
List<Upgrade> get allUpgrades => [
  ...upgrades,
  ...tierTwoUpgrades,
  ...farmUpgrades,
];

/// Ist die Wiese gekauft?
bool hasFarmland(Map<String, int> levels) => (levels['farmland'] ?? 0) > 0;

/// Kann dieses Upgrade gerade gekauft werden (freigeschaltet)?
bool upgradeAvailable(Upgrade u, Map<String, int> levels) {
  if (farmUpgrades.contains(u)) return hasFarmland(levels);
  if (tierTwoUpgrades.contains(u)) return nextTierUnlocked(levels);
  return true;
}

Upgrade? upgradeById(String id) {
  for (final u in allUpgrades) {
    if (u.id == id) return u;
  }
  return null;
}

/// Sind alle Start-Upgrades auf [nextTierUnlockLevel]?
bool nextTierUnlocked(Map<String, int> levels) =>
    upgrades.every((u) => (levels[u.id] ?? 0) >= nextTierUnlockLevel);

const GameConfig baseConfig = GameConfig();

/// Baut die aktuelle Konfiguration aus Basiswerten und Upgrade-Stufen.
GameConfig buildConfig(Map<String, int> levels) {
  var c = baseConfig;
  for (final u in allUpgrades) {
    var l = math.max(0, levels[u.id] ?? 0);
    if (u.maxLevel != null) l = math.min(l, u.maxLevel!);
    if (l > 0) c = u.apply(c, l);
  }
  return c;
}
