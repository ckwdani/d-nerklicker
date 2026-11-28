import 'upgrades_common.dart';

abstract final class FarmUpgradeText {
  static const String farmName = 'Weitere Farm';
  static const String farmDescription = 'Noch eine Farm auf der Wiese.';
  static String farmCount(int count) =>
      '$count ${count == 1 ? 'Farm' : 'Farms'}';

  static const String speedName = 'Bessere Farmen';
  static const String speedDescription =
      'Alle Farms liefern ihre Spieße schneller.';
  static String interval(double seconds) =>
      '1 Spieß pro ${deDuration(seconds)}';
}
