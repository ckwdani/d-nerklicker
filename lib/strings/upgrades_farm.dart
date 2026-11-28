import 'upgrades_common.dart';

abstract final class FarmUpgradeText {
  static const String housingName = 'Größere Behausungen';
  static const String housingDescription =
      'Ein Stall mehr auf der Farm, damit mehr Tiere Platz haben.';
  static String housing(int housings, int animals) =>
      '$housings ${housings == 1 ? 'Stall' : 'Ställe'} · $animals Tiere';

  static const String speedName = 'Bessere Farm';
  static const String speedDescription =
      'Die Tiere liefern ihre Spieße schneller.';
  static String interval(double seconds) =>
      '1 Spieß pro ${deDuration(seconds)} (Grundherde)';
}
