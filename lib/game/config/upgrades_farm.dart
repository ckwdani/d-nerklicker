import '../../strings/upgrades_farm.dart';
import 'game_config.dart';
import 'upgrades_animals.dart';
import 'upgrade.dart';

/// Upgrade-ID für den Ausbau der Behausungen. Andere Teile lesen die Stufe
/// über [GameConfig.housingLevel].
const String housingUpgradeId = 'behausung';

/// Preis der ersten Ausbaustufe und Faktor je weitere Stufe.
const double housingCost = 500;
const double housingCostGrowth = 1.6;

/// Preis „Bessere Farm“ und Faktor je weitere Stufe.
const double farmSpeedCost = 300;
const double farmSpeedCostGrowth = 2;

/// Upgrades auf der Wiese. Sie erscheinen nur dort, und erst nach Farmland.
final List<Upgrade> farmUpgrades = [
  Upgrade(
    id: housingUpgradeId,
    name: FarmUpgradeText.housingName,
    description: FarmUpgradeText.housingDescription,
    baseCost: housingCost,
    costGrowth: housingCostGrowth,
    maxLevel: baseConfig.maxHousingLevel,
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
      farmInterval: c.farmInterval / (1 + c.farmSpeedPerLevel * l),
    ),
    effect: (c) => FarmUpgradeText.interval(c.farmInterval),
  ),
  animalUpgrade,
];
