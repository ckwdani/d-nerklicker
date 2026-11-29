import '../../strings/genetics.dart';

/// Genetischer Tech-Tree: Preise, Voraussetzungen und Tierarten.
abstract final class GeneticsConfig {
  /// Id des Tierarten-Upgrades auf der Farm (Huhn → Rind → Kobe-Rind …).
  static const String animalUpgradeId = 'tierart';

  /// Ab dieser Stufe des Tierarten-Upgrades öffnet das Gen-Labor.
  static const int unlockLevel = 5;

  /// Preis eines Traits je Stufe im Baum (Index = Stufe - 1).
  static const List<double> traitCostPerTier = [
    25000,
    60000,
    150000,
    400000,
    1500000,
  ];

  /// Grundpreis einer Kreuzung zweier Tierarten.
  static const double crossBaseCost = 50000;

  /// Aufpreis je vererbtem Trait in einer Kreuzung.
  static const double crossTraitCost = 20000;

  /// So viele Traits kann eine Kreuzung höchstens mitnehmen.
  static const int crossTraitSlots = 3;

  /// Preis einer Kreuzung mit [traitCount] mitgenommenen Traits.
  static double crossCost(int traitCount) =>
      crossBaseCost + crossTraitCost * traitCount;
}

/// Ist das Gen-Labor freigeschaltet?
bool geneticsUnlocked(Map<String, int> levels) =>
    (levels[GeneticsConfig.animalUpgradeId] ?? 0) >= GeneticsConfig.unlockLevel;

/// Ast im Tech-Tree, eine Spalte in der Oberfläche.
enum GeneBranch { fleisch, wachstum, herde }

/// Ein Evolutionstrait, ein Knoten im Baum.
class GeneTrait {
  const GeneTrait({
    required this.id,
    required this.name,
    required this.description,
    required this.effect,
    required this.branch,
    required this.tier,
    this.requires = const [],
  });

  final String id;
  final String name;

  final String description;

  /// Wirkung als Text für die Oberfläche.
  final String effect;
  final GeneBranch branch;

  /// Stufe im Baum, ab 1. Bestimmt Zeile und Preis.
  final int tier;

  /// Ids der Traits, die vorher gekauft sein müssen.
  final List<String> requires;

  double get cost => GeneticsConfig.traitCostPerTier[tier - 1];
}

/// Alle erforschbaren Traits.
const List<GeneTrait> geneTraits = [
  // Fleisch
  GeneTrait(
    id: 'marmorierung',
    name: GeneticsText.marmorierungName,
    description: GeneticsText.marmorierungDescription,
    effect: GeneticsText.marmorierungEffect,
    branch: GeneBranch.fleisch,
    tier: 1,
  ),
  GeneTrait(
    id: 'doppelmuskel',
    name: GeneticsText.doppelmuskelName,
    description: GeneticsText.doppelmuskelDescription,
    effect: GeneticsText.doppelmuskelEffect,
    branch: GeneBranch.fleisch,
    tier: 2,
    requires: ['marmorierung'],
  ),
  GeneTrait(
    id: 'saftdruesen',
    name: GeneticsText.saftdruesenName,
    description: GeneticsText.saftdruesenDescription,
    effect: GeneticsText.saftdruesenEffect,
    branch: GeneBranch.fleisch,
    tier: 3,
    requires: ['doppelmuskel'],
  ),
  GeneTrait(
    id: 'goldfett',
    name: GeneticsText.goldfettName,
    description: GeneticsText.goldfettDescription,
    effect: GeneticsText.goldfettEffect,
    branch: GeneBranch.fleisch,
    tier: 4,
    requires: ['saftdruesen'],
  ),
  // Wachstum
  GeneTrait(
    id: 'schnellwuchs',
    name: GeneticsText.schnellwuchsName,
    description: GeneticsText.schnellwuchsDescription,
    effect: GeneticsText.schnellwuchsEffect,
    branch: GeneBranch.wachstum,
    tier: 1,
  ),
  GeneTrait(
    id: 'vielfrass',
    name: GeneticsText.vielfrassName,
    description: GeneticsText.vielfrassDescription,
    effect: GeneticsText.vielfrassEffect,
    branch: GeneBranch.wachstum,
    tier: 2,
    requires: ['schnellwuchs'],
  ),
  GeneTrait(
    id: 'riesenwuchs',
    name: GeneticsText.riesenwuchsName,
    description: GeneticsText.riesenwuchsDescription,
    effect: GeneticsText.riesenwuchsEffect,
    branch: GeneBranch.wachstum,
    tier: 3,
    requires: ['vielfrass', 'doppelmuskel'],
  ),
  GeneTrait(
    id: 'zeitraffer',
    name: GeneticsText.zeitrafferName,
    description: GeneticsText.zeitrafferDescription,
    effect: GeneticsText.zeitrafferEffect,
    branch: GeneBranch.wachstum,
    tier: 4,
    requires: ['riesenwuchs'],
  ),
  // Herde
  GeneTrait(
    id: 'kuschelgen',
    name: GeneticsText.kuschelgenName,
    description: GeneticsText.kuschelgenDescription,
    effect: GeneticsText.kuschelgenEffect,
    branch: GeneBranch.herde,
    tier: 1,
  ),
  GeneTrait(
    id: 'zwillinge',
    name: GeneticsText.zwillingeName,
    description: GeneticsText.zwillingeDescription,
    effect: GeneticsText.zwillingeEffect,
    branch: GeneBranch.herde,
    tier: 2,
    requires: ['kuschelgen'],
  ),
  GeneTrait(
    id: 'herdentrieb',
    name: GeneticsText.herdentriebName,
    description: GeneticsText.herdentriebDescription,
    effect: GeneticsText.herdentriebEffect,
    branch: GeneBranch.herde,
    tier: 3,
    requires: ['zwillinge', 'vielfrass'],
  ),
  GeneTrait(
    id: 'drillinge',
    name: GeneticsText.drillingeName,
    description: GeneticsText.drillingeDescription,
    effect: GeneticsText.drillingeEffect,
    branch: GeneBranch.herde,
    tier: 4,
    requires: ['herdentrieb'],
  ),
  // Krönung, braucht alle drei Äste.
  GeneTrait(
    id: 'chimaere',
    name: GeneticsText.chimaereName,
    description: GeneticsText.chimaereDescription,
    effect: GeneticsText.chimaereEffect,
    branch: GeneBranch.wachstum,
    tier: 5,
    requires: ['goldfett', 'zeitraffer', 'drillinge'],
  ),
];

/// Trait mit dieser Id.
GeneTrait geneTrait(String id) => geneTraits.firstWhere((t) => t.id == id);

/// Eine Tierart, die man kreuzen kann.
class GeneSpecies {
  const GeneSpecies({
    required this.id,
    required this.name,
    required this.prefix,
    required this.suffix,
  });

  final String id;
  final String name;

  /// Wortteile für den Namen einer Kreuzung: Vorsilbe des ersten Elternteils
  /// plus Nachsilbe des zweiten, z. B. „Hüh“ + „rind“.
  final String prefix;
  final String suffix;
}

/// Tierarten im Labor, wie die Stufen des Tierarten-Upgrades
/// (Huhn bis Mondkalb).
const List<GeneSpecies> geneSpecies = [
  GeneSpecies(id: 'huhn', name: 'Huhn', prefix: 'Hüh', suffix: 'huhn'),
  GeneSpecies(id: 'rind', name: 'Rind', prefix: 'Rin', suffix: 'rind'),
  GeneSpecies(id: 'kobe', name: 'Kobe-Rind', prefix: 'Ko', suffix: 'kobe'),
  GeneSpecies(id: 'wagyu', name: 'Wagyu A5', prefix: 'Wa', suffix: 'gyu'),
  GeneSpecies(
    id: 'goldwagyu',
    name: 'Goldwagyu',
    prefix: 'Gold',
    suffix: 'gold',
  ),
  GeneSpecies(id: 'mondkalb', name: 'Mondkalb', prefix: 'Mond', suffix: 'kalb'),
];

/// Besondere Namen für einzelne Kreuzungen, Schlüssel „a+b“ in beliebiger
/// Reihenfolge. Alle anderen Paare bekommen einen zusammengesetzten Namen.
const Map<String, String> geneCrossNames = {
  'huhn+rind': 'Rinderhuhn',
  'huhn+kobe': 'Kobe-Gockel',
  'huhn+mondkalb': 'Mondhuhn',
  'wagyu+goldwagyu': 'Platinwagyu',
  'rind+mondkalb': 'Sternenochse',
};

/// Name der Kreuzung von [a] und [b] (Platzhalter).
String crossName(GeneSpecies a, GeneSpecies b) {
  if (a.id == b.id) return GeneticsText.pureBred(a.name);
  final special =
      geneCrossNames['${a.id}+${b.id}'] ?? geneCrossNames['${b.id}+${a.id}'];
  return special ?? '${a.prefix}${b.suffix}';
}

/// Die letzte Kreuzung ist die aktive Zuchtlinie. Ihre ausgewählten Traits
/// wirken zusätzlich zu den bereits erforschten Eigenschaften.
class GeneCross {
  const GeneCross(this.parentA, this.parentB, this.traits);

  final String parentA, parentB;
  final List<String> traits;

  Map<String, Object> toJson() => {
    'parentA': parentA,
    'parentB': parentB,
    'traits': traits,
  };

  static GeneCross? fromJson(Object? value) {
    if (value is! Map) return null;
    final a = value['parentA'], b = value['parentB'], traits = value['traits'];
    if (a is! String || b is! String || traits is! List) return null;
    if (!geneSpecies.any((s) => s.id == a) ||
        !geneSpecies.any((s) => s.id == b) ||
        traits.length > GeneticsConfig.crossTraitSlots ||
        traits.any((t) => t is! String || !geneTraits.any((g) => g.id == t)) ||
        traits.toSet().length != traits.length) {
      return null;
    }
    return GeneCross(a, b, List<String>.unmodifiable(traits.cast<String>()));
  }
}
