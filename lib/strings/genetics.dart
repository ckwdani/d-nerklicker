import 'money.dart';

abstract final class GeneticsText {
  // Labor allgemein
  static const title = 'Gen-Labor';
  static const subtitle = 'Evolution gegen Bares';
  static const open = 'Gen-Labor öffnen';
  static const close = 'Schließen';
  static const entryDescription =
      'Traits kombinieren und Tierarten kreuzen. Ab Tierart Stufe 5.';
  static const tabTree = 'Tech-Tree';
  static const tabCross = 'Kreuzen';
  static String locked(int level, int needed) =>
      'Gesperrt: Tierart auf Stufe $needed bringen ($level/$needed)';
  static const lockedShort = 'Gesperrt';
  static const researched = 'Erforscht';
  static const effect = 'Wirkung';
  static const preview = 'Vorschau';

  // Tech-Tree
  static const branchFleisch = 'Fleisch';
  static const branchWachstum = 'Wachstum';
  static const branchHerde = 'Herde';
  static String tier(int tier) => 'Stufe $tier';
  static const requires = 'Braucht';
  static const noRequirement = 'Keine Voraussetzung';
  static const plannedEffect = 'Geplante Wirkung';
  static String buy(double cost) => 'Erforschen · ${formatEuro(cost)}';
  static const pickTrait = 'Tippe auf einen Trait, um ihn anzusehen.';

  // Kreuzen
  static const parentA = 'Elternteil 1';
  static const parentB = 'Elternteil 2';
  static const pickSpecies = 'Tierart wählen';
  static const result = 'Ergebnis';
  static String traitSlots(int used, int max) => 'Vererbte Traits ($used/$max)';
  static const traitSlotsHint =
      'Wähle bis zu drei Traits, die die Kreuzung mitbekommt.';
  static const researchFirst = 'Erforsche zuerst einen Trait im Tech-Tree.';
  static String cross(double cost) => 'Kreuzen · ${formatEuro(cost)}';
  static String activeCross(String name) => 'Aktive Zuchtlinie: $name';
  static String pureBred(String name) => 'Reinrassiges $name';
  static const crossEmpty = 'Wähle zwei Tierarten.';

  // Traits (Platzhalter)
  static const marmorierungName = 'Marmorierung';
  static const marmorierungDescription =
      'Feine Fettadern ziehen sich durchs Fleisch.';
  static const marmorierungEffect = 'Fleischqualität +10 %';
  static const doppelmuskelName = 'Doppelmuskel';
  static const doppelmuskelDescription =
      'Doppelt so viel Muskel, gleich viel Tier.';
  static const doppelmuskelEffect = 'Spieße 20 % dicker';
  static const saftdruesenName = 'Saftdrüsen';
  static const saftdruesenDescription = 'Das Fleisch bleibt am Grill saftig.';
  static const saftdruesenEffect = 'Weniger „Zu roh!“, +15 Zufriedenheit';
  static const goldfettName = 'Goldfett';
  static const goldfettDescription = 'Glänzt am Spieß wie flüssiges Gold.';
  static const goldfettEffect = 'Dürüm-Preis +25 %';

  static const schnellwuchsName = 'Schnellwuchs';
  static const schnellwuchsDescription = 'Tiere werden schneller erwachsen.';
  static const schnellwuchsEffect = 'Tiere 15 % schneller am Tor';
  static const vielfrassName = 'Vielfraß-Magen';
  static const vielfrassDescription = 'Frisst alles, setzt alles an.';
  static const vielfrassEffect = 'Mehr Fleisch pro Tier';
  static const riesenwuchsName = 'Riesenwuchs';
  static const riesenwuchsDescription = 'Ein Tier passt kaum noch durchs Tor.';
  static const riesenwuchsEffect = 'Jedes Tier ergibt 2 Spieße';
  static const zeitrafferName = 'Zeitraffer-Gene';
  static const zeitrafferDescription = 'Vom Küken zum Spieß in Sekunden.';
  static const zeitrafferEffect = 'Farm-Tempo ×2';

  static const kuschelgenName = 'Kuschelgen';
  static const kuschelgenDescription =
      'Die Tiere laufen sich öfter über den Weg.';
  static const kuschelgenEffect = 'Mehr Herzchen-Kollisionen';
  static const zwillingeName = 'Zwillingsgeburt';
  static const zwillingeDescription = 'Nach jedem Herzchen kommen zwei.';
  static const zwillingeEffect = '+1 Jungtier pro Herzchen';
  static const herdentriebName = 'Herdentrieb';
  static const herdentriebDescription =
      'Die Herde findet von selbst den Weg zum Tor.';
  static const herdentriebEffect = 'Spieße am Tor sammeln sich von selbst';
  static const drillingeName = 'Drillingsgeburt';
  static const drillingeDescription = 'Drei auf einen Streich.';
  static const drillingeEffect = '+2 Jungtiere pro Herzchen';

  static const chimaereName = 'Döner-Chimäre';
  static const chimaereDescription =
      'Das perfekte Spießtier. Die Wissenschaft schweigt dazu.';
  static const chimaereEffect = 'Alle Traits wirken doppelt';
}
