/// Restaurant-Kette: erscheint, wenn die Bude ganz renoviert ist
/// (letzte Stufe von „Bude renovieren“). Die Franchise-Lizenz öffnet die
/// Restaurantkarte, auf der man weitere Filialen kauft.
library;

import '../../strings/upgrades_chain.dart';
import 'upgrade.dart';

// ---------- Upgrades ----------

/// Preis der Franchise-Lizenz (einmalig).
const double franchiseCost = 100000;

/// Filialleiter: Preis, Faktor je Stufe und Gewinnplus je Stufe
/// (0,25 = +25 % auf den positiven Ertrag aller Filialen).
const double managerCost = 40000;
const double managerCostGrowth = 1.8;
const double managerIncomePerLevel = 1.8;

/// Marketing: Preis, Faktor je Stufe und wie stark die Anlaufzeit
/// umkämpfter Standorte sinkt (Anlaufzeit ÷ (1 + Stufe × Wert)).
const double marketingCost = 30000;
const double marketingCostGrowth = 2;
const double marketingRampPerLevel = 0.3;
const int marketingMaxLevel = 8;

/// So oft (Sekunden) zahlen die Filialen in die Kasse ein.
const double branchPayoutInterval = 1;

// ---------- Standorte ----------

enum SiteKind {
  /// Billig, wenig Gewinn.
  cheap,

  /// Teuer, viel Gewinn.
  premium,

  /// Anfangs Verlust (Konkurrenz nebenan), wird mit der Zeit zum besten
  /// Standort.
  contested,
}

/// Ein Standort auf der Restaurantkarte.
class RestaurantSite {
  const RestaurantSite({
    required this.id,
    required this.name,
    required this.kind,
    required this.cost,
    required this.income,
    required this.x,
    required this.y,
    this.startIncome,
    this.rampTime = 0,
  });

  final String id;
  final String name;
  final SiteKind kind;

  /// Kaufpreis in Euro.
  final double cost;

  /// Gewinn in Euro pro Sekunde (bei umkämpften: nach der Anlaufzeit).
  final double income;

  /// Nur umkämpft: Gewinn direkt nach dem Kauf (negativ = Verlust).
  final double? startIncome;

  /// Nur umkämpft: Sekunden, bis [income] erreicht ist.
  final double rampTime;

  /// Lage auf der Karte, 0..1 von links oben.
  final double x, y;

  /// Gewinn pro Sekunde nach [age] Sekunden im Besitz.
  /// [incomeFactor] wirkt nur auf Gewinn, nie auf Verlust;
  /// [rampFactor] verkürzt die Anlaufzeit.
  double incomeAt(
    double age, {
    double incomeFactor = 1,
    double rampFactor = 1,
  }) {
    var v = income;
    final start = startIncome;
    final ramp = rampTime * rampFactor;
    if (start != null && ramp > 0 && age < ramp) {
      v = start + (income - start) * (age / ramp);
    }
    return v > 0 ? v * incomeFactor : v;
  }
}

/// Lage der Stammbude auf der Karte.
const double homeSiteX = 0.46, homeSiteY = 0.55;

/// Alle Standorte. Fiktive Viertel, keine echten Orte.
const List<RestaurantSite> restaurantSites = [
  RestaurantSite(
    id: 'vorstadt',
    name: 'Vorstadt',
    kind: SiteKind.cheap,
    cost: 15000,
    income: 80,
    x: 0.14,
    y: 0.80,
  ),
  RestaurantSite(
    id: 'gewerbegebiet',
    name: 'Gewerbegebiet',
    kind: SiteKind.cheap,
    cost: 25000,
    income: 200,
    x: 0.84,
    y: 0.78,
  ),
  RestaurantSite(
    id: 'bahnhof',
    name: 'Bahnhofsviertel',
    kind: SiteKind.cheap,
    cost: 245000,
    income: 300,
    x: 0.66,
    y: 0.58,
  ),
  RestaurantSite(
    id: 'altstadt',
    name: 'Altstadt',
    kind: SiteKind.premium,
    cost: 180000,
    income: 500,
    x: 0.30,
    y: 0.34,
  ),
  RestaurantSite(
    id: 'einkaufsmeile',
    name: 'Einkaufsmeile',
    kind: SiteKind.premium,
    cost: 400000,
    income: 500,
    x: 0.56,
    y: 0.22,
  ),
  RestaurantSite(
    id: 'campus',
    name: 'Uni-Campus',
    kind: SiteKind.contested,
    cost: 90000,
    income: 5000,
    startIncome: -1000,
    rampTime: 480,
    x: 0.82,
    y: 0.30,
  ),
  RestaurantSite(
    id: 'kreuzung',
    name: 'Kebab-Kreuzung',
    kind: SiteKind.contested,
    cost: 220000,
    income: 900,
    startIncome: -180,
    rampTime: 720,
    x: 0.20,
    y: 0.58,
  ),
];

RestaurantSite? siteById(String id) {
  for (final s in restaurantSites) {
    if (s.id == id) return s;
  }
  return null;
}

/// Upgrades der Restaurant-Kette in der Reihenfolge der Spalte.
final List<Upgrade> chainUpgrades = [
  Upgrade(
    id: 'franchise',
    name: ChainUpgradeText.franchiseName,
    description: ChainUpgradeText.franchiseDescription,
    baseCost: franchiseCost,
    costGrowth: 1,
    maxLevel: 1,
    apply: (c, l) => c.copyWith(chainOwned: true),
    effect: (c) => c.chainOwned
        ? ChainUpgradeText.franchiseOwned
        : ChainUpgradeText.franchiseMissing,
  ),
  Upgrade(
    id: 'filialleiter',
    name: ChainUpgradeText.managerName,
    description: ChainUpgradeText.managerDescription,
    baseCost: managerCost,
    costGrowth: managerCostGrowth,
    apply: (c, l) => c.copyWith(
      branchIncomeFactor:
          c.branchIncomeFactor * (1 + managerIncomePerLevel * l),
    ),
    effect: (c) => ChainUpgradeText.income(c.branchIncomeFactor),
  ),
  Upgrade(
    id: 'marketing',
    name: ChainUpgradeText.marketingName,
    description: ChainUpgradeText.marketingDescription,
    baseCost: marketingCost,
    costGrowth: marketingCostGrowth,
    maxLevel: marketingMaxLevel,
    apply: (c, l) => c.copyWith(
      branchRampFactor: c.branchRampFactor / (1 + marketingRampPerLevel * l),
    ),
    effect: (c) => ChainUpgradeText.ramp(c.branchRampFactor),
  ),
];
