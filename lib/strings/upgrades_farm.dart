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
  static String interval(double seconds) => seconds < 1
      ? '${deNum(1 / seconds, 1)} Tiere/s ins Tor'
      : 'Ins Tor nach ${deDuration(seconds)}';

  static const truckName = 'Spieß-Transport';
  static const truckDescription =
      'Trucks bringen Farmspieße zur Bude. Jede Stufe verdoppelt den Durchsatz und die laufenden Kosten in Spielgeld.';
  static String truckRate(double rate, double costPerSecond) => rate == 0
      ? 'Kein Truck'
      : '${deNum(rate, 0)} Spieße/s · ${deNum(costPerSecond, 2)} €/s';
}
