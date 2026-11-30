/// Zentrale Spielwerte. Upgrades verändern nur diese Werte, die
/// Spiellogik liest ausschließlich aus [GameConfig].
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
    //this.pricePerSatisfaction = 0.0225,
    this.pricePerSatisfaction = 0.09,
    this.saleInterval = 2,
    this.saleSpeedPerSatisfaction = 0.3,
    //this.saleSpeedPerSatisfaction = 0.035,
    this.shortCutPenalty = 1,
    this.satisfactionBonus = 0,
    this.satisfactionGain = 1,
    this.wearPerFullCut = 0.012,
    this.newSpitCost = 120,
    this.farmSpitsPerRefill = 1,
    this.rawPenalty = 2,
    this.lengthBonus = 1.2,
    this.wellDoneBonus = 0.3,
    this.cutBothWays = false,
    this.ingredients = 0,
    this.reverseThreshold = 6,
    this.knifeWearShare = 0.5,
    this.knifeWidthPerLevel = 0.04,
    this.farmOwned = false,
    this.farmInterval = 40,
    this.farmSpeedPerLevel = 0.25,
    this.farmSpeedLevel = 0,
    this.truckLevel = 0,
    this.housingLevel = 0,
    this.farmBaseAnimals = 6,
    this.farmAnimalsPerHousing = 5,
    this.farmStartAnimals = 4,
    this.farmBreedingAnimals = 2,
    this.farmAnimalsPerHousingPurchase = 3,
    this.farmAnimalArrivalInterval = 20,
    this.farmIndustryThresholds = const [0, 3, 6, 10, 15],
    this.gateProcessSeconds = 4,
    this.gateOutputCapacity = 6,
    this.gateSpitsPerAnimal = 1,
    this.priceFactor = 1,
    this.cutterOwned = false,
    this.cutterInterval = 4,
    this.cutterYield = 1,
    this.cutterRawChance = 0.3,
    this.cutterShortChance = 0.3,
    this.cutterBigChance = 0.15,
    this.cutterMinNormal = 0.1,
    this.cutterNormalPortion = 0.7,
    this.cutterBigPortion = 1.0,
    this.cutterShortPortion = 0.25,
    this.cutterWearFactor = 1,
    this.autoRestock = false,
    this.renovation = 0,
    this.chainOwned = false,
    this.branchIncomeFactor = 1,
    this.branchRampFactor = 1,
    this.animalTier = 0,
    this.geneLabTier = 5,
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

  /// So viele Farm-Spieße vom Lager braucht ein leerer Spieß
  /// (steigt mit dem dichteren Dönerfleisch).
  final int farmSpitsPerRefill;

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

  // ---------- Farm ----------
  //
  // Es gibt genau eine Farm. Ihre Behausungen (Ställe) wachsen mit jeder
  // Ausbaustufe, und mit ihnen die Zahl der Tiere, die herumlaufen dürfen.
  // Je produktiver die Farm, desto industrieller sieht sie aus.

  /// Ist die Farm gekauft (Upgrade „Farmland“)?
  final bool farmOwned;

  /// Sekunden, die ein ausgewachsenes Tier auf der Farm herumläuft, bevor
  /// es selbst ins Döner-Tor läuft (Standard: 40 s).
  final double farmInterval;

  /// Je Stufe „Bessere Farm“ so viel schneller: Abstand =
  /// farmInterval / (1 + Wert) ^ Stufe.
  final double farmSpeedPerLevel;

  /// Gekaufte Stufen „Bessere Farm“. Zählt für die Industrie-Optik mit.
  final int farmSpeedLevel;

  /// Transport-Flotte: Stufe 0 bedeutet Selbstabholung am Tor.
  final int truckLevel;

  /// Gelieferte Spieße pro Sekunde; jede Stufe verdoppelt den Durchsatz.
  double get truckSpitsPerSecond => truckLevel == 0
      ? 0
      : math.pow(2, math.min(truckLevel - 1, 30)).toDouble();

  /// Laufende Betriebskosten der Trucks in Spielgeld pro Sekunde.
  double get truckCostPerSecond => truckSpitsPerSecond * 0.5;

  /// Ausbaustufe der Behausungen, 0 = ein einzelner Stall.
  /// Es stehen immer `housingLevel + 1` Behausungen auf der Farm.
  final int housingLevel;

  /// Tierkapazität ohne Ausbau.
  final int farmBaseAnimals;

  /// So viele Tiere mehr fasst jede weitere Behausung.
  final int farmAnimalsPerHousing;

  /// So viele Tiere stehen auf der Farm, wenn man sie kauft.
  final int farmStartAnimals;

  /// So viele Tiere bleiben immer als Zuchttiere da und laufen nicht ins
  /// Tor, damit sich die Herde weiter vermehren kann.
  final int farmBreedingAnimals;

  /// So viele Tiere kommen mit jeder gekauften Behausungsstufe dazu.
  final int farmAnimalsPerHousingPurchase;

  /// Hat die Farm weniger als [farmBreedingAnimals] Tiere (zu wenige zum
  /// Vermehren), kommt alle so viele Sekunden eins dazu. 0 schaltet das aus.
  /// Sonst wächst die Herde nur durch Geburten und Ausbau.
  final double farmAnimalArrivalInterval;

  /// Ab welcher Produktivität ([farmProductivity]) die Farm die nächste
  /// Optikstufe erreicht. Index = Stufe, der erste Wert sollte 0 sein.
  /// Stufennamen: `FarmText.industryStageNames`.
  final List<int> farmIndustryThresholds;

  /// Anzahl der Behausungen auf der Farm.
  int get housingCount => housingLevel + 1;

  /// So viele Tiere passen gerade auf die Farm.
  int get farmAnimalCapacity =>
      farmBaseAnimals + farmAnimalsPerHousing * housingLevel;

  /// Produktivität der Farm für die Optik: Behausungen + Tempo-Stufen.
  int get farmProductivity => housingLevel + farmSpeedLevel;

  /// Optikstufe der Farm: 0 = Bauernhof … letzte = Fleischfabrik.
  int get farmIndustryStage {
    var stage = 0;
    for (var i = 0; i < farmIndustryThresholds.length; i++) {
      if (farmProductivity >= farmIndustryThresholds[i]) stage = i;
    }
    return stage;
  }

  // ---------- Tor (Tiere werden zu Dönerspießen) ----------

  /// Sekunden im Tor, bis am Ende der Dönerspieß herauskommt.
  final double gateProcessSeconds;

  /// So viele Spieße liegen höchstens am Ausgang. Ist er voll (zusammen mit
  /// den Tieren, die schon unterwegs oder im Tor sind), schickt die Farm keine
  /// weiteren Tiere los, bis man einsammelt.
  final int gateOutputCapacity;

  /// Dönerspieße pro Tier, das durchs Tor läuft.
  final int gateSpitsPerAnimal;

  // ---------- Preis ----------

  /// Faktor auf den Verkaufspreis (die Tierart der Farm hebt ihn).
  final double priceFactor;

  // ---------- Automatischer Dönerschneider (Der Gerät) ----------

  /// Ist der automatische Dönerschneider gekauft?
  final bool cutterOwned;

  /// Sekunden pro vollständiger Abwärts- oder Aufwärtsfahrt (Standard: 4 s).
  final double cutterInterval;

  double get cutterCutsPerSecond => 1 / cutterInterval;

  /// Dürüm pro automatischem Schnitt.
  final int cutterYield;

  /// Zusätzliche Fehleranfälligkeit bei einem teilweise rohen Spieß (0..1).
  final double cutterRawChance;

  /// Grundchance auf zu wenig Fleisch bei einem vollen Spieß (0..1).
  final double cutterShortChance;

  /// Chance auf viel Fleisch bei einem vollen Spieß (0..1).
  final double cutterBigChance;

  /// Mindestchance auf einen normalen Schnitt, egal wie die anderen stehen.
  final double cutterMinNormal;

  /// Anteil der Spießhöhe bei normal / viel / zu wenig Fleisch. Bestimmt
  /// Zufriedenheit und Abnutzung wie bei einem Handschnitt.
  final double cutterNormalPortion;

  final double cutterBigPortion;

  final double cutterShortPortion;

  /// Abnutzung des gemeinsamen Spießes je Geräteschnitt, relativ zu einem
  /// Handschnitt gleicher Größe ([wearPerFullCut]).
  final double cutterWearFactor;

  // ---------- Einkäufer ----------

  /// Kauft automatisch einen neuen Spieß, wenn der alte leer ist. Nimmt
  /// zuerst einen Spieß vom Farm-Lager, sonst kauft er, sobald das Geld reicht.
  final bool autoRestock;

  // ---------- Bude renovieren ----------

  /// Renovierungsstufe der Bude, 0 = Schmuddelbude. Bestimmt den Hintergrund.
  final int renovation;

  // ---------- Restaurant-Kette ----------

  /// Ist die Franchise-Lizenz gekauft? Dann gibt es die Restaurantkarte.
  final bool chainOwned;

  /// Faktor auf den positiven Ertrag aller Filialen (Filialleiter).
  final double branchIncomeFactor;

  /// Faktor auf die Anlaufzeit umkämpfter Standorte (Marketing, < 1 = schneller).
  final double branchRampFactor;
  // ---------- Tierart der Farm ----------

  /// Tierart auf der Farm, 0 = Huhn. Nur sie verbessert die Fleischqualität.
  /// Index in `animalNames` (siehe `upgrades_animals.dart`).
  final int animalTier;

  /// Ab dieser Tierart-Stufe ist der Gen-Tech-Tree freigeschaltet.
  final int geneLabTier;

  /// Ist der Gen-Tech-Tree freigeschaltet?
  bool get geneLabUnlocked => animalTier >= geneLabTier;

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
    int? farmSpitsPerRefill,
    double? rawPenalty,
    double? lengthBonus,
    double? wellDoneBonus,
    bool? cutBothWays,
    int? ingredients,
    double? reverseThreshold,
    double? knifeWearShare,
    double? knifeWidthPerLevel,
    bool? farmOwned,
    double? farmInterval,
    double? farmSpeedPerLevel,
    int? farmSpeedLevel,
    int? truckLevel,
    int? housingLevel,
    int? farmBaseAnimals,
    int? farmAnimalsPerHousing,
    int? farmStartAnimals,
    int? farmBreedingAnimals,
    int? farmAnimalsPerHousingPurchase,
    double? farmAnimalArrivalInterval,
    List<int>? farmIndustryThresholds,
    double? gateProcessSeconds,
    int? gateOutputCapacity,
    int? gateSpitsPerAnimal,
    double? priceFactor,
    bool? cutterOwned,
    double? cutterInterval,
    int? cutterYield,
    double? cutterRawChance,
    double? cutterShortChance,
    double? cutterBigChance,
    double? cutterMinNormal,
    double? cutterNormalPortion,
    double? cutterBigPortion,
    double? cutterShortPortion,
    double? cutterWearFactor,
    bool? autoRestock,
    int? renovation,
    bool? chainOwned,
    double? branchIncomeFactor,
    double? branchRampFactor,
    int? animalTier,
    int? geneLabTier,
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
      farmSpitsPerRefill: farmSpitsPerRefill ?? this.farmSpitsPerRefill,
      rawPenalty: rawPenalty ?? this.rawPenalty,
      lengthBonus: lengthBonus ?? this.lengthBonus,
      wellDoneBonus: wellDoneBonus ?? this.wellDoneBonus,
      cutBothWays: cutBothWays ?? this.cutBothWays,
      ingredients: ingredients ?? this.ingredients,
      reverseThreshold: reverseThreshold ?? this.reverseThreshold,
      knifeWearShare: knifeWearShare ?? this.knifeWearShare,
      knifeWidthPerLevel: knifeWidthPerLevel ?? this.knifeWidthPerLevel,
      farmOwned: farmOwned ?? this.farmOwned,
      farmInterval: farmInterval ?? this.farmInterval,
      farmSpeedPerLevel: farmSpeedPerLevel ?? this.farmSpeedPerLevel,
      farmSpeedLevel: farmSpeedLevel ?? this.farmSpeedLevel,
      truckLevel: truckLevel ?? this.truckLevel,
      housingLevel: housingLevel ?? this.housingLevel,
      farmBaseAnimals: farmBaseAnimals ?? this.farmBaseAnimals,
      farmAnimalsPerHousing:
          farmAnimalsPerHousing ?? this.farmAnimalsPerHousing,
      farmStartAnimals: farmStartAnimals ?? this.farmStartAnimals,
      farmBreedingAnimals: farmBreedingAnimals ?? this.farmBreedingAnimals,
      farmAnimalsPerHousingPurchase:
          farmAnimalsPerHousingPurchase ?? this.farmAnimalsPerHousingPurchase,
      farmAnimalArrivalInterval:
          farmAnimalArrivalInterval ?? this.farmAnimalArrivalInterval,
      farmIndustryThresholds:
          farmIndustryThresholds ?? this.farmIndustryThresholds,
      gateProcessSeconds: gateProcessSeconds ?? this.gateProcessSeconds,
      gateOutputCapacity: gateOutputCapacity ?? this.gateOutputCapacity,
      gateSpitsPerAnimal: gateSpitsPerAnimal ?? this.gateSpitsPerAnimal,
      priceFactor: priceFactor ?? this.priceFactor,
      cutterOwned: cutterOwned ?? this.cutterOwned,
      cutterInterval: cutterInterval ?? this.cutterInterval,
      cutterYield: cutterYield ?? this.cutterYield,
      cutterRawChance: cutterRawChance ?? this.cutterRawChance,
      cutterShortChance: cutterShortChance ?? this.cutterShortChance,
      cutterBigChance: cutterBigChance ?? this.cutterBigChance,
      cutterMinNormal: cutterMinNormal ?? this.cutterMinNormal,
      cutterNormalPortion: cutterNormalPortion ?? this.cutterNormalPortion,
      cutterBigPortion: cutterBigPortion ?? this.cutterBigPortion,
      cutterShortPortion: cutterShortPortion ?? this.cutterShortPortion,
      cutterWearFactor: cutterWearFactor ?? this.cutterWearFactor,
      autoRestock: autoRestock ?? this.autoRestock,
      renovation: renovation ?? this.renovation,
      chainOwned: chainOwned ?? this.chainOwned,
      branchIncomeFactor: branchIncomeFactor ?? this.branchIncomeFactor,
      branchRampFactor: branchRampFactor ?? this.branchRampFactor,
      animalTier: animalTier ?? this.animalTier,
      geneLabTier: geneLabTier ?? this.geneLabTier,
    );
  }
}

/// Die Basiswerte ohne Upgrades.
const GameConfig baseConfig = GameConfig();
