abstract final class UpgradePanelStrings {
  static const title = 'Upgrades';
  static const farmTitle = 'Farm-Upgrades';
  static const newlyUnlocked = 'Neu freigeschaltet';
  static const proTitle = 'Profi-Upgrades';
  static const proUnlockHint = 'Mit Farmland kommen die Profi-Upgrades.';
  static const chainTitle = 'Restaurant-Kette';
  static const chainUnlockHint =
      'Ist die Bude zum Döner-Palast renoviert, kommen weitere Restaurants.';
  static const purchased = 'Gekauft';
  static const allPurchased = 'Alles gekauft';
  static const cutterTitle = 'Upgrades für den Gerät';
  static const cutterHint =
      'Je besser der Spieß durchgegart und je voller er ist, '
      'desto besser fallen die Schnitte aus.';

  // Aushang: Rubriken wie Menükategorien.
  static const categoryShop = 'Bude';
  static const categoryNew = 'Neu im Angebot';
  static const categoryPro = 'Profi';
  static const categoryFarm = 'Farm';
  static const categoryChain = 'Filialen';
  static const chainCondition = 'Nach dem Döner-Palast';
  static const comingSoon = 'DEMNÄCHST';
  static const proCondition = 'Mit Farmland';
  static const maxed = 'Max';
  static const goldCaption = 'Gold-Stufe';
  static const buyCaption = 'Kaufen';

  // Upgrade-Leiste rechts am Handy.
  static const railFarm = 'Farm';
  static const railChain = 'Kette';
  static const railAll = 'Alle';
  static const railOpenAll = 'Alle Upgrades mit Details öffnen';

  static String articles(int count) =>
      count == 1 ? '1 Artikel' : '$count Artikel';
  static String fromLevel(int level) => 'ab Stufe $level';
  static String allAtLevel(int level) => 'Alle auf Stufe $level';
  static String levelOf(int value, int max) => 'Stufe $value/$max';
  static String levelCaption(int value) => 'Stufe $value';

  static String tierUnlockHint(int level) =>
      'Neue Upgrades gibt es, wenn alle auf Stufe $level sind.';
  static String level(int value) => 'Stufe $value';
  static String effectChange(String now, String next) => '$now → $next';
  static String buy(String price) => 'Kaufen · $price';
  static String buyLevel(int level, String price) => 'Stufe $level · $price';
}
