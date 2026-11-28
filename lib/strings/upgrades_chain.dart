import 'upgrades_common.dart';

abstract final class ChainUpgradeText {
  static const String franchiseName = 'Franchise-Lizenz';
  static const String franchiseDescription =
      'Der Döner-Palast ist fertig, jetzt geht es in die Stadt: schaltet die '
      'Restaurantkarte frei, auf der man weitere Filialen kauft.';
  static const String franchiseOwned = 'Restaurantkarte offen';
  static const String franchiseMissing = 'Noch keine Lizenz';

  static const String managerName = 'Filialleiter';
  static const String managerDescription =
      'Bessere Leute in den Filialen: Jede bringt mehr Gewinn.';
  static String income(double factor) => '×${deNum(factor, 2)} Filialgewinn';

  static const String marketingName = 'Marketing';
  static const String marketingDescription =
      'Flyer, Gutscheine, Plakate: Umkämpfte Standorte kommen schneller '
      'aus den roten Zahlen.';
  static String ramp(double factor) => '${(factor * 100).round()} % Anlaufzeit';
}
