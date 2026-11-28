import 'upgrades_common.dart';

abstract final class AnimalUpgradeText {
  static const String name = 'Bessere Tierart';
  static const String description =
      'Edlere Tiere auf der Farm: besseres Fleisch, zufriedenere Kunden und '
      'höhere Preise, aber die Tiere brauchen länger.';

  /// Tierarten, Index = Stufe (0 = Start mit Hühnern).
  static const List<String> animalNames = [
    'Huhn',
    'Rind',
    'Kobe-Rind',
    'Wagyu A5',
    'Goldwagyu',
    'Mondkalb',
  ];

  static String nextAnimal(String name) => 'Nächstes Tier: $name';
  static String nextAnimalUnlocksLab(String name) =>
      'Nächstes Tier: $name, danach öffnet das Gen-Labor';
  static String effect(String animal, double priceFactor) =>
      '$animal · ×${deNum(priceFactor, 1)} Preis';
  static const String labUnlocked = 'Gen-Labor freigeschaltet';
}
