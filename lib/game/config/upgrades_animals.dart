/// Tierart der Farm: die einzige Stelle, an der sich die Fleischqualität
/// verbessern lässt (ersetzt das frühere „Premium Dönerfleisch“).
library;

import '../../strings/upgrades_animals.dart';
import 'game_config.dart';
import 'upgrade.dart';

/// Upgrade-ID. Der Gen-Tech-Tree liest diese Stufe aus.
const String animalUpgradeId = 'tierart';

/// Tierarten, Index = Stufe (0 = Huhn, Start).
const List<String> animalNames = AnimalUpgradeText.animalNames;

/// Preis der ersten Tierart und Faktor je weitere Stufe.
const double animalCost = 2000;
const double animalCostGrowth = 2.2;

/// Fester Zufriedenheitsbonus je Stufe.
const double animalSatisfaction = 15;

/// Zusätzlicher Faktor je Stufe auf die Zufriedenheit pro Schnitt.
const double animalGainPerLevel = 0.15;

/// So viel teurer wird jeder Dürüm je Stufe (0,2 = +20 %).
const double animalPricePerLevel = 0.2;

/// So viel länger braucht die Farm je Stufe (0,25 = +25 %).
const double animalFarmTimePerLevel = 0.25;

/// Ab dieser Stufe öffnet der genetische Tech-Tree (Gen-Labor), Wert aus
/// `GameConfig.geneLabTier`.
final int geneLabUnlockLevel = baseConfig.geneLabTier;

final Upgrade animalUpgrade = Upgrade(
  id: animalUpgradeId,
  name: AnimalUpgradeText.name,
  description: AnimalUpgradeText.description,
  baseCost: animalCost,
  costGrowth: animalCostGrowth,
  maxLevel: animalNames.length - 1,
  levelNames: animalNames,
  nextHint: (next) {
    if (next < 1 || next >= animalNames.length) return null;
    return next == geneLabUnlockLevel
        ? AnimalUpgradeText.nextAnimalUnlocksLab(animalNames[next])
        : AnimalUpgradeText.nextAnimal(animalNames[next]);
  },
  apply: (c, l) => c.copyWith(
    animalTier: l,
    satisfactionBonus: c.satisfactionBonus + animalSatisfaction * l,
    satisfactionGain: c.satisfactionGain * (1 + animalGainPerLevel * l),
    priceFactor: c.priceFactor * (1 + animalPricePerLevel * l),
    farmInterval: c.farmInterval * (1 + animalFarmTimePerLevel * l),
  ),
  effect: (c) => c.geneLabUnlocked
      ? AnimalUpgradeText.labUnlocked
      : AnimalUpgradeText.effect(animalNames[c.animalTier], c.priceFactor),
);
