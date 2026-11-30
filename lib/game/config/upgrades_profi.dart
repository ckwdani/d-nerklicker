/// Profi-Upgrades: werden mit Farmland freigeschaltet.
library;

import 'dart:math' as math;

import '../../strings/upgrades_common.dart';
import '../../strings/upgrades_profi.dart';
import 'game_config.dart';
import 'upgrade.dart';

// ---------- Automatischer Dönerschneider (Der Gerät) ----------

/// Preis für den Gerät (einmalig).
const double cutterCost = 2500;

/// Qualität: Je Stufe sinken die Chancen auf zu roh und zu wenig Fleisch
/// um diesen Anteil des Startwerts (0,1 = −10 % je Stufe).
const double cutterQualityStep = 0.1;

/// Höchste Qualitätsstufe; rohes Fleisch bleibt auch dann ein Hindernis.
const int cutterQualityMaxLevel = 10;

/// Jede Stufe multipliziert die Schnittrate mit diesem Faktor
/// (1,2 = +20 % je Stufe, 2 = Verdopplung).
const double cutterSpeedFactor = 1.5;

/// Besseres Messer für den Gerät: so viele Dürüm mehr pro Schnitt je Stufe.
const int cutterYieldStep = 2;

// ---------- Dichteres Dönerfleisch ----------

/// Platzhalter-Namen, Index = Stufe.
const List<String> densityNames = ProfiUpgradeText.densityNames;

/// Je Stufe hält der Spieß so viel länger (0,25 = +25 %).
const double densityPerLevel = 0.25;

/// Preis eines neuen Spießes je Dichte-Stufe: Kurve und Wachstumswert.
/// Standard: exponentiell ×2, also eine Verdopplung je Stufe.
const CostGrowth densitySpitCostGrowth = CostGrowth.exponential;
const double densitySpitCostStep = 2;

/// Faktor auf [GameConfig.newSpitCost] bei Dichte-Stufe [level].
double densitySpitCostFactor(int level) =>
    densitySpitCostGrowth.factor(densitySpitCostStep, level);

/// Farm-Spieße je Füllung je Dichte-Stufe: Kurve und Wachstumswert. Muss
/// langsamer steigen als der Preis, damit sich die Farm lohnt. Standard:
/// linear +0,5 je Stufe (abgerundet), also 1, 1, 2, 2, 3 … 18 auf Stufe 35.
const CostGrowth densityFarmSpitGrowth = CostGrowth.linear;
const double densityFarmSpitStep = 1.5;

/// Farm-Spieße, die ein leerer Spieß bei Dichte-Stufe [level] braucht.
/// Zum Austauschen nur diese Funktion (oder die beiden Werte oben) ändern.
int densityFarmSpits(int level) => math.max(
  1,
  densityFarmSpitGrowth.factor(densityFarmSpitStep, level).floor(),
);

// ---------- Einkäufer ----------

/// Preis für den Einkäufer (einmalig).
const double buyerCost = 3000;

// ---------- Bude renovieren ----------

/// Platzhalter-Namen der Renovierungsstufen, Index = Stufe.
const List<String> renovationNames = ProfiUpgradeText.renovationNames;

/// Preis der ersten Renovierung und Faktor je weitere Stufe.
//const double renovationCost = 5000;
const double renovationCost = 5000;
const double renovationCostGrowth = 1.8;

/// Fester Zufriedenheitsbonus je Renovierungsstufe.
const double renovationSatisfaction = 400;

/// Zusätzlicher Faktor je Stufe auf die Zufriedenheit pro Schnitt.
const double renovationGainPerLevel = 1.2;

/// Profi-Upgrades in der Reihenfolge der Leiste.
final List<Upgrade> profiUpgrades = [
  Upgrade(
    id: 'schneider',
    name: ProfiUpgradeText.cutterName,
    description: ProfiUpgradeText.cutterDescription,
    baseCost: cutterCost,
    costGrowth: 1,
    maxLevel: 1,
    apply: (c, l) => c.copyWith(cutterOwned: true),
    effect: (c) => c.cutterOwned
        ? ProfiUpgradeText.cutter(c.cutterYield, c.cutterCutsPerSecond)
        : ProfiUpgradeText.notOwned,
  ),
  Upgrade(
    id: 'dichte',
    name: ProfiUpgradeText.densityName,
    description: ProfiUpgradeText.densityDescription,
    baseCost: 1500,
    costGrowth: 2,
    maxLevel: densityNames.length - 1,
    levelNames: densityNames,
    apply: (c, l) => c.copyWith(
      wearPerFullCut: c.wearPerFullCut / (1 + densityPerLevel * l),
      newSpitCost: c.newSpitCost * densitySpitCostFactor(l),
      farmSpitsPerRefill: densityFarmSpits(l),
    ),
    effect: (c) => ProfiUpgradeText.density(
      (0.999 / c.wearPerFullCut).ceil(),
      c.farmSpitsPerRefill,
    ),
  ),
  Upgrade(
    id: 'renovierung',
    name: ProfiUpgradeText.renovationName,
    description: ProfiUpgradeText.renovationDescription,
    baseCost: renovationCost,
    costGrowth: renovationCostGrowth,
    maxLevel: renovationNames.length - 1,
    levelNames: renovationNames,
    apply: (c, l) => c.copyWith(
      renovation: l,
      satisfactionBonus: c.satisfactionBonus + renovationSatisfaction * l,
      satisfactionGain: c.satisfactionGain * (1 + renovationGainPerLevel * l),
    ),
    effect: (c) => UpgradeText.satisfaction(
      (renovationSatisfaction * c.renovation).round(),
      1 + renovationGainPerLevel * c.renovation,
    ),
  ),
  Upgrade(
    id: 'einkaeufer',
    name: ProfiUpgradeText.buyerName,
    description: ProfiUpgradeText.buyerDescription,
    baseCost: buyerCost,
    costGrowth: 1,
    maxLevel: 1,
    apply: (c, l) => c.copyWith(autoRestock: true),
    effect: (c) =>
        c.autoRestock ? ProfiUpgradeText.autoRestock : ProfiUpgradeText.noBuyer,
  ),
];

/// Unter-Upgrades des Geräts, im Aufklappmenü seiner Karte.
final List<Upgrade> cutterUpgrades = [
  Upgrade(
    id: 'schneider_qualitaet',
    name: ProfiUpgradeText.qualityName,
    description: ProfiUpgradeText.qualityDescription,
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
        ProfiUpgradeText.quality(c.cutterRawChance, c.cutterShortChance),
  ),
  Upgrade(
    id: 'schneider_tempo',
    name: ProfiUpgradeText.speedName,
    description: ProfiUpgradeText.speedDescription,
    baseCost: 600,
    costGrowth: 1.4,
    parent: 'schneider',
    apply: (c, l) => c.copyWith(
      cutterInterval: c.cutterInterval / math.pow(cutterSpeedFactor, l),
    ),
    effect: (c) => ProfiUpgradeText.cutterRate(c.cutterCutsPerSecond),
  ),
  Upgrade(
    id: 'schneider_messer',
    name: UpgradeText.knifeName,
    description: ProfiUpgradeText.knifeDescription,
    baseCost: 1000,
    costGrowth: 1.4,
    parent: 'schneider',
    apply: (c, l) => c.copyWith(
      cutterYield: (c.cutterYield + cutterYieldStep * (l * 0.7)).toInt(),
    ),
    effect: (c) => UpgradeText.perCut(c.cutterYield),
  ),
];
