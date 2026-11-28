import '../../strings/upgrades_common.dart';
import '../../strings/upgrades_tier_two.dart';
import 'upgrade.dart';

/// Zutaten in der Reihenfolge, in der sie auf dem Tresen auftauchen.
/// Jede Zutat ist eine Stufe von „Bessere Zutaten“, die Liste bestimmt also
/// die Höchststufe (12). Ab der siebten Zutat stehen die Schalen in zwei
/// Reihen.
const List<String> ingredientNames = TierTwoUpgradeText.ingredientNames;

/// Fester Zufriedenheitsbonus je Zutaten-Stufe.
const double ingredientSatisfaction = 10;

/// Zusätzlicher Faktor je Zutaten-Stufe auf die Zufriedenheit, die ein
/// Schnitt bringt (0,1 = +10 % je Stufe, also ×2,2 bei allen 12 Zutaten).
const double ingredientGainPerLevel = 0.1;

/// Upgrades, die freigeschaltet werden, wenn alle Start-Upgrades auf
/// [nextTierUnlockLevel] sind.
final List<Upgrade> tierTwoUpgrades = [
  Upgrade(
    id: 'zutaten',
    name: TierTwoUpgradeText.ingredientsName,
    description: TierTwoUpgradeText.ingredientsDescription,
    baseCost: 400,
    costGrowth: 1.8,
    maxLevel: ingredientNames.length,
    apply: (c, l) => c.copyWith(
      ingredients: l,
      satisfactionBonus: c.satisfactionBonus + ingredientSatisfaction * l,
      satisfactionGain: c.satisfactionGain * (1 + ingredientGainPerLevel * l),
    ),
    effect: (c) => UpgradeText.satisfaction(
      c.ingredients * ingredientSatisfaction.round(),
      1 + ingredientGainPerLevel * c.ingredients,
    ),
    nextHint: (l) => l <= ingredientNames.length
        ? TierTwoUpgradeText.nextIngredient(ingredientNames[l - 1])
        : null,
  ),
  Upgrade(
    id: 'farmland',
    name: TierTwoUpgradeText.farmlandName,
    description: TierTwoUpgradeText.farmlandDescription,
    baseCost: farmlandCost,
    costGrowth: 1,
    maxLevel: 1,
    apply: (c, l) => c.copyWith(farmCount: c.farmCount + 1),
    effect: (c) => c.farmCount > 0
        ? TierTwoUpgradeText.meadowOwned
        : TierTwoUpgradeText.noMeadow,
  ),
];

/// Preis für Farmland in Euro.
const double farmlandCost = 1500;
