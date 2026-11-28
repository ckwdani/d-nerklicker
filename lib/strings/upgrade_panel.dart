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

  static String tierUnlockHint(int level) =>
      'Neue Upgrades gibt es, wenn alle auf Stufe $level sind.';
  static String level(int value) => 'Stufe $value';
  static String effectChange(String now, String next) => '$now → $next';
  static String buy(String price) => 'Kaufen · $price';
  static String buyLevel(int level, String price) => 'Stufe $level · $price';
}
