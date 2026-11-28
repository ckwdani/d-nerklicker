import 'game_config.dart';
import 'upgrade.dart';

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
    effect: (c) => '1 Spieß pro ${deDuration(c.farmInterval)}',
  ),
];
