import 'upgrades_common.dart';

abstract final class ProfiUpgradeText {
  static const String cutterName = 'Automatischer Dönerschneider';
  static const String cutterDescription =
      'Der Gerät schneidet von allein. Aufklappen für seine eigenen Upgrades.';
  static const String notOwned = 'Noch nicht gekauft';
  static String cutterRate(double rate) => '${deNum(rate, 2)} Schnitte/s';
  static String cutter(int count, double rate) =>
      '${UpgradeText.perCut(count)} · ${cutterRate(rate)}';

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
    'Neutronenstern-Fleisch',
    'Weißer-Zwerg-Kebab',
    'Quark-Gluon-Hack',
    'Ereignishorizont',
    'Singularitäts-Spieß',
    'Raumzeit-Falte',
    'Dunkle Materie',
    'Hawking-Grill',
    'Wurmloch-Füllung',
    'Pulsar-Kalb',
    'Quasar-Glut',
    'Supernova-Presse',
    'Antimaterie-Lamm',
    'Higgs-Hack',
    'Gravitationswelle',
    'Tachyonen-Teller',
    'Planck-Portion',
    'Kosmische Saite',
    'Galaxien-Gyros',
    'Zeitkristall',
    'Vakuum-Verdichter',
    'Entropie-Bremse',
    'Fraktal-Fleisch',
    'Paralleluniversum',
    'Multiversum-Marinade',
    'Urknall-Rezept',
    'Gottesteilchen',
    'Omega-Punkt',
    'Unendlichkeitsspieß',
    'Der Eine Döner',
  ];
  static String fullCuts(int count) => '$count volle Schnitte pro Spieß';
  static String density(int cuts, int farmSpits) =>
      '${fullCuts(cuts)}, ${farmSpits == 1 ? '1 Farm-Spieß' : '$farmSpits Farm-Spieße'} je Füllung';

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
      'Jede Stufe erhöht die Schnitte pro Sekunde.';
  static const String knifeDescription =
      'Mehr Dürüm pro automatischem Schnitt.';
}
