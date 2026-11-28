import 'upgrades_common.dart';

abstract final class FarmUpgradeText {
  static const String housingName = 'Größere Behausungen';
  static const String housingDescription =
      'Ein Stall mehr auf der Farm, mehr Platz und gleich ein paar neue '
      'Tiere dazu.';
  static String housing(int housings, int animals) =>
      '$housings ${housings == 1 ? 'Stall' : 'Ställe'} · $animals Tiere';

  static const String speedName = 'Bessere Farm';
  static const String speedDescription =
      'Die Tiere sind schneller reif fürs Döner-Tor.';
  static String interval(double seconds) =>
      'Ins Tor nach ${deDuration(seconds)}';
}
