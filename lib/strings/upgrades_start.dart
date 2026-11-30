import 'upgrades_common.dart';

abstract final class StartUpgradeText {
  static const String rotationName = 'Schnellere Drehung';
  static const String rotationDescription = 'Der Spieß dreht sich schneller.';
  static String rotation(double seconds) => '${deNum(seconds, 1)} s pro Runde';

  static const String heatingName = 'Besseres Heating';
  static const String heatingDescription =
      'Der Grill brät das Fleisch schneller durch.';
  static String heating(double factor) => '${deNum(factor, 1)}× Hitze';

  static const String twoSidedName = 'Zweiseitig';
  static const String twoSidedDescription =
      'Ein zweiter Grill heizt den Spieß von allen Seiten.';

  static const String knifeDescription = 'Ein Schnitt ergibt mehr Dürüm.';
  static const String goldenKnifeHint =
      'Goldene Stufe: Das Messer schneidet in beide Richtungen.';
  static String knife(int count, bool bothWays) =>
      '${UpgradeText.perCut(count)}${bothWays ? ', hoch und runter' : ''}';
}
