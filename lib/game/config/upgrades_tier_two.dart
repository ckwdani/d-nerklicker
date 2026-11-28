import 'upgrade.dart';

/// Zutaten in der Reihenfolge, in der sie auf dem Tresen auftauchen.
const List<String> ingredientNames = [
  'Salat',
  'Tomaten',
  'Gurken',
  'Knoblauchsauce',
  'Scharfe Sauce',
  'Kräutersauce',
];

/// Fester Zufriedenheitsbonus je Zutaten-Stufe.
const double ingredientSatisfaction = 10;

/// Zusätzlicher Faktor je Zutaten-Stufe auf die Zufriedenheit, die ein
/// Schnitt bringt (0,1 = +10 % je Stufe, also ×1,6 bei allen 6 Zutaten).
const double ingredientGainPerLevel = 0.1;

/// Upgrades, die freigeschaltet werden, wenn alle Start-Upgrades auf
/// [nextTierUnlockLevel] sind.
final List<Upgrade> tierTwoUpgrades = [
  Upgrade(
    id: 'zutaten',
    name: 'Bessere Zutaten',
    description:
        'Frische Zutaten auf dem Tresen machen die Kunden zufriedener.',
    baseCost: 400,
    costGrowth: 1.8,
    maxLevel: ingredientNames.length,
    apply: (c, l) => c.copyWith(
      ingredients: l,
      satisfactionBonus: c.satisfactionBonus + ingredientSatisfaction * l,
      satisfactionGain: c.satisfactionGain * (1 + ingredientGainPerLevel * l),
    ),
    effect: (c) =>
        '+${c.ingredients * ingredientSatisfaction.round()} Zufriedenheit, '
        '×${deNum(1 + ingredientGainPerLevel * c.ingredients, 1)} pro Schnitt',
    nextHint: (l) => l <= ingredientNames.length
        ? 'Nächste Zutat: ${ingredientNames[l - 1]}'
        : null,
  ),
  Upgrade(
    id: 'farmland',
    name: 'Farmland',
    description:
        'Eine Wiese mit der ersten Farm. Über den Farms-Knopf links oben '
        'erreichbar, dort wachsen Dönerspieße.',
    baseCost: farmlandCost,
    costGrowth: 1,
    maxLevel: 1,
    apply: (c, l) => c.copyWith(farmCount: c.farmCount + 1),
    effect: (c) => c.farmCount > 0 ? 'Wiese gekauft' : 'Keine Wiese',
  ),
];

/// Preis für Farmland in Euro.
const double farmlandCost = 1500;
