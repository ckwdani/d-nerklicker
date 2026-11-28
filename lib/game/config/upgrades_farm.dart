import '../../strings/upgrades_farm.dart';
import 'game_config.dart';
import 'upgrades_animals.dart';
import 'upgrade.dart';

/// Upgrades auf der Wiese. Sie erscheinen nur dort, und erst nach Farmland.
final List<Upgrade> farmUpgrades = [
  Upgrade(
    id: 'farm',
    name: FarmUpgradeText.farmName,
    description: FarmUpgradeText.farmDescription,
    baseCost: 500,
    costGrowth: 1.6,
    maxLevel: baseConfig.maxFarms - 1,
    apply: (c, l) => c.copyWith(farmCount: c.farmCount + l),
    effect: (c) => FarmUpgradeText.farmCount(c.farmCount),
  ),
  Upgrade(
    id: 'farmbesser',
    name: FarmUpgradeText.speedName,
    description: FarmUpgradeText.speedDescription,
    baseCost: 300,
    costGrowth: 2,
    apply: (c, l) => c.copyWith(
      farmInterval: c.farmInterval / (1 + c.farmSpeedPerLevel * l),
    ),
    effect: (c) => FarmUpgradeText.interval(c.farmInterval),
  ),
  animalUpgrade,
];
