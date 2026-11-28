/// Profi-Upgrades: werden mit Farmland freigeschaltet.
library;

import 'dart:math' as math;

import 'upgrade.dart';

// ---------- Automatischer Dönerschneider (Der Gerät) ----------

/// Preis für den Gerät (einmalig).
const double cutterCost = 2500;

/// Qualität: Je Stufe sinken die Chancen auf zu roh und zu wenig Fleisch
/// um diesen Anteil des Startwerts (0,1 = −10 % je Stufe).
const double cutterQualityStep = 0.1;

/// Höchste Qualitätsstufe (bei 10 × 10 % ist nichts mehr zu roh).
const int cutterQualityMaxLevel = 10;

/// Geschwindigkeit: Der Abstand zwischen zwei Schnitten sinkt je Stufe um
/// diesen Anteil (0,1 = −10 %, also 4 s → 3,6 s → 3,24 s …).
const double cutterSpeedStep = 0.1;

/// Besseres Messer für den Gerät: so viele Dürüm mehr pro Schnitt je Stufe.
const int cutterYieldStep = 1;

// ---------- Premium Dönerfleisch ----------

/// Platzhalter-Namen der Fleischsorten, Index = Stufe.
const List<String> premiumNames = [
  'Normal',
  'Hähnchen',
  'Steak',
  'Kobe-Rind',
  'Wagyu A5',
  'Goldwagyu',
  'Mondkalb',
];

/// Fester Zufriedenheitsbonus je Premium-Stufe.
const double premiumSatisfaction = 15;

/// Zusätzlicher Faktor je Stufe auf die Zufriedenheit pro Schnitt
/// (wirkt vor allem bei viel Fleisch, wo am meisten dazukommt).
const double premiumGainPerLevel = 0.15;

/// So viel teurer wird jeder Dürüm je Stufe (0,2 = +20 %).
const double premiumPricePerLevel = 0.2;

/// So viel länger brauchen die Farms je Stufe (0,25 = +25 %).
const double premiumFarmTimePerLevel = 0.25;

// ---------- Dichteres Dönerfleisch ----------

/// Platzhalter-Namen, Index = Stufe.
const List<String> densityNames = [
  'Normal',
  'Separatoren',
  'Trainierte Kühe',
  'Marathon-Kühe',
  'Genmodifikation',
  'Schwarzes-Loch-Presse',
];

/// Je Stufe hält der Spieß so viel länger (0,25 = +25 %).
const double densityPerLevel = 0.25;

// ---------- Einkäufer ----------

/// Preis für den Einkäufer (einmalig).
const double buyerCost = 3000;

// ---------- Bude renovieren ----------

/// Platzhalter-Namen der Renovierungsstufen, Index = Stufe.
const List<String> renovationNames = [
  'Schmuddelbude',
  'Frisch geputzt',
  'Neue Fliesen',
  'Bistro',
  'Lounge',
  'Döner-Palast',
];

/// Preis der ersten Renovierung und Faktor je weitere Stufe.
const double renovationCost = 5000;
const double renovationCostGrowth = 2.5;

/// Fester Zufriedenheitsbonus je Renovierungsstufe.
const double renovationSatisfaction = 40;

/// Zusätzlicher Faktor je Stufe auf die Zufriedenheit pro Schnitt.
const double renovationGainPerLevel = 0.2;

/// Profi-Upgrades in der Reihenfolge der Leiste.
final List<Upgrade> profiUpgrades = [
  Upgrade(
    id: 'schneider',
    name: 'Automatischer Dönerschneider',
    description:
        'Der Gerät schneidet von allein. Aufklappen für seine eigenen '
        'Upgrades.',
    baseCost: cutterCost,
    costGrowth: 1,
    maxLevel: 1,
    apply: (c, l) => c.copyWith(cutterOwned: true),
    effect: (c) => c.cutterOwned
        ? '${c.cutterYield} Dürüm alle ${deNum(c.cutterInterval, 1)} s'
        : 'Noch nicht gekauft',
  ),
  Upgrade(
    id: 'premium',
    name: 'Premium Dönerfleisch',
    description:
        'Besseres Fleisch: zufriedenere Kunden und höhere Preise, aber die '
        'Farms brauchen länger.',
    baseCost: 2000,
    costGrowth: 2.2,
    maxLevel: premiumNames.length - 1,
    levelNames: premiumNames,
    apply: (c, l) => c.copyWith(
      satisfactionBonus: c.satisfactionBonus + premiumSatisfaction * l,
      satisfactionGain: c.satisfactionGain * (1 + premiumGainPerLevel * l),
      priceFactor: c.priceFactor * (1 + premiumPricePerLevel * l),
      farmInterval: c.farmInterval * (1 + premiumFarmTimePerLevel * l),
    ),
    effect: (c) => '×${deNum(c.priceFactor, 1)} Preis',
  ),
  Upgrade(
    id: 'dichte',
    name: 'Dichteres Dönerfleisch',
    description: 'Mehr Fleisch auf gleichem Raum: Der Spieß hält länger.',
    baseCost: 1500,
    costGrowth: 2,
    maxLevel: densityNames.length - 1,
    levelNames: densityNames,
    apply: (c, l) => c.copyWith(
      wearPerFullCut: c.wearPerFullCut / (1 + densityPerLevel * l),
    ),
    effect: (c) =>
        '${(0.999 / c.wearPerFullCut).ceil()} volle Schnitte pro Spieß',
  ),
  Upgrade(
    id: 'renovierung',
    name: 'Bude renovieren',
    description:
        'Teuer, aber die Bude wird mit jeder Stufe aufgeräumter und '
        'edler. Kunden lieben es.',
    baseCost: renovationCost,
    costGrowth: renovationCostGrowth,
    maxLevel: renovationNames.length - 1,
    levelNames: renovationNames,
    apply: (c, l) => c.copyWith(
      renovation: l,
      satisfactionBonus: c.satisfactionBonus + renovationSatisfaction * l,
      satisfactionGain: c.satisfactionGain * (1 + renovationGainPerLevel * l),
    ),
    effect: (c) =>
        '+${(renovationSatisfaction * c.renovation).round()} Zufriedenheit, '
        '×${deNum(1 + renovationGainPerLevel * c.renovation, 1)} pro Schnitt',
  ),
  Upgrade(
    id: 'einkaeufer',
    name: 'Einkäufer',
    description:
        'Steckt einen neuen Spieß auf, sobald der alte leer ist: zuerst vom '
        'Farm-Lager, sonst gekauft, sobald das Geld reicht.',
    baseCost: buyerCost,
    costGrowth: 1,
    maxLevel: 1,
    apply: (c, l) => c.copyWith(autoRestock: true),
    effect: (c) => c.autoRestock ? 'Kauft automatisch nach' : 'Kein Einkäufer',
  ),
];

/// Unter-Upgrades des Geräts, im Aufklappmenü seiner Karte.
final List<Upgrade> cutterUpgrades = [
  Upgrade(
    id: 'schneider_qualitaet',
    name: 'Qualität',
    description: 'Seltener zu roh und seltener zu wenig Fleisch.',
    baseCost: 800,
    costGrowth: 1.8,
    maxLevel: cutterQualityMaxLevel,
    parent: 'schneider',
    apply: (c, l) {
      final k = math.max(0.0, 1 - cutterQualityStep * l);
      return c.copyWith(
        cutterRawChance: c.cutterRawChance * k,
        cutterShortChance: c.cutterShortChance * k,
      );
    },
    effect: (c) =>
        '${(c.cutterRawChance * 100).round()} % roh, '
        '${(c.cutterShortChance * 100).round()} % zu wenig',
  ),
  Upgrade(
    id: 'schneider_tempo',
    name: 'Geschwindigkeit',
    description: 'Der Gerät schneidet öfter.',
    baseCost: 600,
    costGrowth: 1.7,
    parent: 'schneider',
    apply: (c, l) => c.copyWith(
      cutterInterval:
          c.cutterInterval * math.pow(1 - cutterSpeedStep, l).toDouble(),
    ),
    effect: (c) => 'alle ${deNum(c.cutterInterval, 2)} s',
  ),
  Upgrade(
    id: 'schneider_messer',
    name: 'Besseres Messer',
    description: 'Mehr Dürüm pro automatischem Schnitt.',
    baseCost: 1000,
    costGrowth: 2.2,
    parent: 'schneider',
    apply: (c, l) =>
        c.copyWith(cutterYield: c.cutterYield + cutterYieldStep * l),
    effect: (c) => '${c.cutterYield} Dürüm pro Schnitt',
  ),
];
