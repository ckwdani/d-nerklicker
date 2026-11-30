import 'dart:math' as math;

import '../../strings/upgrades_common.dart';
import '../../strings/upgrades_start.dart';
import 'game_config.dart';
import 'upgrade.dart';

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
    name: StartUpgradeText.rotationName,
    description: StartUpgradeText.rotationDescription,
    baseCost: 55,
    costGrowth: 1.2,
    // +20 % Drehgeschwindigkeit je Stufe: 12 s → 6 s pro Runde auf Stufe 5.
    apply: (c, l) => c.copyWith(rotSpeed: c.rotSpeed * (1 + 0.2 * l)),
    effect: (c) => StartUpgradeText.rotation(math.pi * 2 / c.rotSpeed),
  ),
  Upgrade(
    id: 'heizung',
    name: StartUpgradeText.heatingName,
    description: StartUpgradeText.heatingDescription,
    baseCost: 140,
    costGrowth: 1.2,
    // +30 % Bratgeschwindigkeit je Stufe: 2,5× auf Stufe 5.
    apply: (c, l) => c.copyWith(cookRate: c.cookRate * (1 + 0.3 * l)),
    effect: (c) => StartUpgradeText.heating(c.cookRate / baseConfig.cookRate),
  ),
  Upgrade(
    id: 'messer',
    name: UpgradeText.knifeName,
    description: StartUpgradeText.knifeDescription,
    baseCost: 55,
    costGrowth: 1.3,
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
    effect: (c) => StartUpgradeText.knife(c.yieldPerCut, c.cutBothWays),
    goldenLevel: messerBothWaysLevel,
    nextHint: (l) =>
        l == messerBothWaysLevel ? StartUpgradeText.goldenKnifeHint : null,
  ),
];

/// Ab dieser Messer-Stufe schneidet das Messer auch beim Hochziehen.
const int messerBothWaysLevel = 6;
