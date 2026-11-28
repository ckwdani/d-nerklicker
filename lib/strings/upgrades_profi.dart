import 'upgrades_common.dart';

abstract final class ProfiUpgradeText {
  static const String cutterName = 'Automatischer Dönerschneider';
  static const String cutterDescription =
      'Der Gerät schneidet von allein. Aufklappen für seine eigenen Upgrades.';
  static const String notOwned = 'Noch nicht gekauft';
  static String cutterRate(double rate) => '${deNum(rate, 2)} Schnitte/s';
  static String cutter(int count, double rate) =>
      '${UpgradeText.perCut(count)} · ${cutterRate(rate)}';

  static const String premiumName = 'Premium Dönerfleisch';
  static const String premiumDescription =
      'Besseres Fleisch: zufriedenere Kunden und höhere Preise, aber die '
      'Farms brauchen länger.';
  static const List<String> premiumNames = [
    'Normal',
    'Hähnchen',
    'Steak',
    'Kobe-Rind',
    'Wagyu A5',
    'Goldwagyu',
    'Mondkalb',
  ];
  static String price(double factor) => '×${deNum(factor, 1)} Preis';

  static const String densityName = 'Dichteres Dönerfleisch';
  static const String densityDescription =
      'Mehr Fleisch auf gleichem Raum: Der Spieß hält länger.';
  static const List<String> densityNames = [
    'Normal',
    'Separatoren',
    'Trainierte Kühe',
    'Marathon-Kühe',
    'Genmodifikation',
    'Schwarzes-Loch-Presse',
  ];
  static String fullCuts(int count) => '$count volle Schnitte pro Spieß';

  static const String renovationName = 'Bude renovieren';
  static const String renovationDescription =
      'Teuer, aber die Bude wird mit jeder Stufe aufgeräumter und '
      'edler. Kunden lieben es.';
  static const List<String> renovationNames = [
    'Schmuddelbude',
    'Frisch geputzt',
    'Neue Fliesen',
    'Bistro',
    'Lounge',
    'Döner-Palast',
  ];

  static const String buyerName = 'Einkäufer';
  static const String buyerDescription =
      'Steckt einen neuen Spieß auf, sobald der alte leer ist: zuerst vom '
      'Farm-Lager, sonst gekauft, sobald das Geld reicht.';
  static const String autoRestock = 'Kauft automatisch nach';
  static const String noBuyer = 'Kein Einkäufer';

  static const String qualityName = 'Qualität';
  static const String qualityDescription =
      'Seltener zu roh und seltener zu wenig Fleisch.';
  static String quality(double rawChance, double shortChance) =>
      '${(rawChance * 100).round()} % Rohfleisch-Risikofaktor, '
      '${(shortChance * 100).round()} % Grundchance auf zu wenig';

  static const String speedName = 'Geschwindigkeit';
  static const String speedDescription =
      'Jede Stufe verdoppelt die Schnitte pro Sekunde.';
  static const String knifeDescription =
      'Mehr Dürüm pro automatischem Schnitt.';
}
