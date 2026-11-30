import 'dart:math' as math;

import '../../strings/upgrades_farm.dart';
import 'game_config.dart';
import 'upgrades_animals.dart';
import 'upgrade.dart';

/// Upgrade-ID für den Ausbau der Behausungen. Andere Teile lesen die Stufe
/// über [GameConfig.housingLevel].
const String housingUpgradeId = 'behausung';

/// Preis der ersten Ausbaustufe und Faktor je weitere Stufe.
const double housingCost = 600;
const double housingCostGrowth = 1.4;

/// Preis „Bessere Farm“ und Faktor je weitere Stufe.
const double farmSpeedCost = 500;
const double farmSpeedCostGrowth = 1.6;

/// Upgrades auf der Wiese. Sie erscheinen nur dort, und erst nach Farmland.
final List<Upgrade> farmUpgrades = [
  Upgrade(
    id: housingUpgradeId,
    name: FarmUpgradeText.housingName,
    description: FarmUpgradeText.housingDescription,
    baseCost: housingCost,
    costGrowth: housingCostGrowth,
    apply: (c, l) => c.copyWith(housingLevel: c.housingLevel + l),
    effect: (c) =>
        FarmUpgradeText.housing(c.housingCount, c.farmAnimalCapacity),
  ),
  Upgrade(
    id: 'farmbesser',
    name: FarmUpgradeText.speedName,
    description: FarmUpgradeText.speedDescription,
    baseCost: farmSpeedCost,
    costGrowth: farmSpeedCostGrowth,
    apply: (c, l) => c.copyWith(
      farmSpeedLevel: c.farmSpeedLevel + l,
      farmInterval: math.max(
        1e-9,
        c.farmInterval / math.pow(1 + c.farmSpeedPerLevel, l),
      ),
    ),
    effect: (c) => FarmUpgradeText.interval(c.farmInterval),
  ),
  Upgrade(
    id: 'farm_trucks',
    name: FarmUpgradeText.truckName,
    description: FarmUpgradeText.truckDescription,
    baseCost: 1200,
    costGrowth: 2,
    apply: (c, l) => c.copyWith(truckLevel: l),
    effect: (c) =>
        FarmUpgradeText.truckRate(c.truckSpitsPerSecond, c.truckCostPerSecond),
  ),
  animalUpgrade,
];
