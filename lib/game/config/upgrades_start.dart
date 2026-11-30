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
    baseCost: heatingBaseCost,
    costGrowth: heatingCostGrowth,
    // +30 % Bratgeschwindigkeit je Stufe: 2,5× auf Stufe 5.
    apply: (c, l) =>
        c.copyWith(cookRate: c.cookRate * (1 + heatingPerLevel * l)),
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

// ---------- Heating ----------

/// Preis der ersten Heating-Stufe und Faktor je weitere Stufe.
const double heatingBaseCost = 140;
const double heatingCostGrowth = 1.2;

/// Zusätzliche Bratgeschwindigkeit je Heating-Stufe (0,3 = +30 %).
const double heatingPerLevel = 0.3;

/// Ab dieser Heating-Stufe gibt es das Upgrade „Zweiseitig“.
const int twoSidedUnlockLevel = 20;

/// Upgrades, die am Heating hängen. Sie zählen nicht zu den Start-Upgrades
/// (also nicht für [nextTierUnlocked]) und erscheinen in der Leiste direkt
/// hinter dem Heating, sobald es [twoSidedUnlockLevel] erreicht.
final List<Upgrade> heatingUpgrades = [
  // Zweiseitig: heizt den Spieß von allen Seiten. Eigenes Upgrade, das
  // genauso steigt wie das normale Heating (+30 % je Stufe, Preis ×1,2) und
  // beim Preis dort anfängt, wo das Heating bei der Freischaltung steht.
  // Noch ohne eigene Grafik.
  Upgrade(
    id: twoSidedHeatingId,
    name: StartUpgradeText.twoSidedName,
    description: StartUpgradeText.twoSidedDescription,
    baseCost:
        (heatingBaseCost *
                math.pow(heatingCostGrowth, twoSidedUnlockLevel) *
                100)
            .roundToDouble() /
        100,
    costGrowth: heatingCostGrowth,
    apply: (c, l) =>
        c.copyWith(cookRate: c.cookRate * (1 + heatingPerLevel * l)),
    effect: (c) => StartUpgradeText.heating(c.cookRate / baseConfig.cookRate),
  ),
];

/// ID des Upgrades „Zweiseitig“.
const String twoSidedHeatingId = 'heizung_zweiseitig';

/// Ist „Zweiseitig“ freigeschaltet (Heating auf [twoSidedUnlockLevel])?
bool twoSidedUnlocked(Map<String, int> levels) =>
    (levels['heizung'] ?? 0) >= twoSidedUnlockLevel;

/// Start-Upgrades, wie sie im Laden angeboten werden: freigeschaltete
/// Heating-Upgrades stehen direkt hinter dem Heating.
List<Upgrade> offeredStartUpgrades(Map<String, int> levels) => [
  for (final u in upgrades) ...[
    u,
    if (u.id == 'heizung' && twoSidedUnlocked(levels)) ...heatingUpgrades,
  ],
];

/// Ab dieser Messer-Stufe schneidet das Messer auch beim Hochziehen.
const int messerBothWaysLevel = 6;
