/// Alle Spielwerte und Upgrades. Die Werte liegen aufgeteilt in
/// `lib/game/config/`:
///
/// * `game_config.dart`: Basiswerte ([GameConfig])
/// * `upgrade.dart`: die Upgrade-Klasse
/// * `upgrades_start.dart`: Drehung, Heating, Messer
/// * `upgrades_tier_two.dart`: Zutaten, Farmland (ab Stufe 5 überall)
/// * `upgrades_farm.dart`: Upgrades auf der Wiese
/// * `upgrades_animals.dart`: Tierart der Farm (Fleischqualität, Gen-Labor)
/// * `genetics.dart`: Gen-Labor (Tech-Tree, Kreuzen), noch ohne Logik
/// * `upgrades_profi.dart`: Gerät, Dichte, Renovierung, Einkäufer (ab Farmland)
/// * `upgrades_chain.dart`: Restaurant-Kette und Standorte der
///   Restaurantkarte (ab fertig renovierter Bude)
library;

// NOTE: THIS VERSION IS THE MAIN IDEA WHEN merging branches. Those are the main visual ideas. Take some inspirations from others. But do not change the main visuals.

import 'dart:math' as math;

import 'config/game_config.dart';
import 'config/upgrade.dart';
import 'config/upgrades_chain.dart';
import 'config/upgrades_animals.dart';
import 'config/upgrades_farm.dart';
import 'config/upgrades_profi.dart';
import 'config/upgrades_start.dart';
import 'config/upgrades_tier_two.dart';

export 'config/game_config.dart';
export 'config/genetics.dart';
export 'config/upgrade.dart';
export 'config/upgrades_chain.dart';
export 'config/upgrades_animals.dart';
export 'config/upgrades_farm.dart';
export 'config/upgrades_profi.dart';
export 'config/upgrades_start.dart';
export 'config/upgrades_tier_two.dart';

/// Alle Upgrades, Start-Upgrades zuerst.
List<Upgrade> get allUpgrades => [
  ...upgrades,
  ...tierTwoUpgrades,
  ...profiUpgrades,
  ...cutterUpgrades,
  ...farmUpgrades,
  ...chainUpgrades,
];

/// Ist die Wiese gekauft?
bool hasFarmland(Map<String, int> levels) => (levels['farmland'] ?? 0) > 0;

/// Kann dieses Upgrade gerade gekauft werden (freigeschaltet)?
bool upgradeAvailable(Upgrade u, Map<String, int> levels) {
  final parent = u.parent;
  if (parent != null && (levels[parent] ?? 0) <= 0) return false;
  if (farmUpgrades.contains(u) ||
      profiUpgrades.contains(u) ||
      cutterUpgrades.contains(u)) {
    return hasFarmland(levels);
  }
  if (tierTwoUpgrades.contains(u)) return nextTierUnlocked(levels);
  if (chainUpgrades.contains(u)) {
    if (!chainUnlocked(levels)) return false;
    return u.id == 'franchise' || hasChain(levels);
  }
  return true;
}

Upgrade? upgradeById(String id) {
  for (final u in allUpgrades) {
    if (u.id == id) return u;
  }
  return null;
}

/// Ist die Bude auf der letzten Renovierungsstufe? Dann erscheint die
/// Spalte der Restaurant-Kette.
bool chainUnlocked(Map<String, int> levels) =>
    (levels['renovierung'] ?? 0) >= renovationNames.length - 1;

/// Ist die Franchise-Lizenz gekauft (Restaurantkarte offen)?
bool hasChain(Map<String, int> levels) =>
    chainUnlocked(levels) && (levels['franchise'] ?? 0) > 0;

/// Ist der genetische Tech-Tree (Gen-Labor) freigeschaltet? Das passiert,
/// sobald die Tierart der Farm Stufe [geneLabUnlockLevel] erreicht.
bool geneLabUnlocked(Map<String, int> levels) =>
    (levels[animalUpgradeId] ?? 0) >= geneLabUnlockLevel;

/// Sind alle Start-Upgrades auf [nextTierUnlockLevel]?
bool nextTierUnlocked(Map<String, int> levels) =>
    upgrades.every((u) => (levels[u.id] ?? 0) >= nextTierUnlockLevel);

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
