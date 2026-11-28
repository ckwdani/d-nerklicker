import '../game/config/upgrade.dart' show deDuration;
import 'money.dart';

abstract final class RestaurantMapText {
  static const title = 'Restaurantkarte';
  static const signHeader = 'KARTE';
  static const signLabel = 'Restaurants';
  static const signLabelNew = 'Karte · Neu!';
  static const signAction = 'STADTPLAN ÖFFNEN';
  static const signClose = 'KARTE SCHLIESSEN';
  static const back = 'Zur Bude';
  static const open = 'Restaurantkarte öffnen';
  static const home = 'Stammbude';
  static const homeInfo = 'Hier hat alles angefangen. Hier schneidest du.';
  static const owned = 'Deine Filiale';
  static const buy = 'Filiale kaufen';
  static const close = 'Schließen';
  static const now = 'jetzt';

  /// Kurzer Text auf der Infokarte je Standort.
  static String flavor(String id) => switch (id) {
    'vorstadt' => 'Reihenhäuser, Rasenmäher, ein hungriger Fußballverein.',
    'gewerbegebiet' => 'Mittagspause in Warnweste. Nicht schick, aber treu.',
    'bahnhof' => 'Pendler im Laufschritt, Döner auf die Hand.',
    'altstadt' => 'Kopfsteinpflaster und Touristen mit dicker Geldbörse.',
    'einkaufsmeile' => 'Die teuerste Ecke der Stadt. Hier isst man gesehen.',
    'campus' => 'Zwei Mensen und ein Falafelwagen. Erstmal Preiskampf.',
    'kreuzung' => 'Drei Buden an einer Ecke. Wer durchhält, gewinnt alles.',
    _ => '',
  };

  /// Viertelnamen, die auf den Stadtplan gedruckt sind.
  static const districts = [
    'ALTSTADT',
    'BAHNHOFSVIERTEL',
    'GEWERBEGEBIET',
    'VORSTADT',
    'STADTPARK',
  ];
  static const legendCheap = 'Günstig';
  static const legendPremium = 'Teuer';
  static const legendContested = 'Umkämpft';
  static const kindCheap = 'Günstiger Standort';
  static const kindPremium = 'Teurer Standort';
  static const kindContested = 'Umkämpfter Standort';

  static String perSecond(double v) => '${v > 0 ? '+' : ''}${formatEuro(v)}/s';
  static String total(double v) => 'Filialen: ${perSecond(v)}';
  static String ramp(double from, double to, double seconds) =>
      '${perSecond(from)} → ${perSecond(to)} in ${deDuration(seconds)}';
  static String rampLeft(double seconds) =>
      'noch ${deDuration(seconds)} bis zum Ziel';
  static String price(double v) => formatEuro(v);
  static String pinLabel(String name, String kind, bool owned) =>
      '$name, $kind${owned ? ', gekauft' : ''}';
}
