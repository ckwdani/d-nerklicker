abstract final class GameScreenStrings {
  static const classicSkin = 'Zum klassischen Look wechseln';
  static const photoSkin = 'Zum Foto-Look wechseln';
  static const photoLabel = 'Foto';
  static const comicLabel = 'Comic';
  static const skewerSemantics =
      'Dönerspieß. Nach unten ziehen, um zu schneiden.';
  static const satisfaction = 'Zufriedenheit';
  static const cash = 'Kasse';
  static const stock = 'Dürüm da';
  static const mute = 'Ton ausschalten';
  static const unmute = 'Ton einschalten';
  static const emptySpit = 'Der Spieß ist leer!';
  static const cuttingHint =
      'Zieh mit dem Finger von oben nach unten über den Spieß. '
      'Nur braunes Fleisch zählt. Fertige Dürüm warten auf Kunden. '
      'Frisch geschnittene Stellen müssen erst wieder braten.';
  static const restart = 'Neu starten';
  static const confirmRestart = 'Wirklich?';
  static const loadingImages = 'Bilder werden geladen';
  static const loadingFailed = 'Bilder konnten nicht geladen werden.';
  static const retryLoading = 'Erneut versuchen';
  static String loadingProgress(int loaded, int total) =>
      '$loaded von $total Bildern';

  static String satisfactionValue(double value) {
    final rounded = (value * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.toInt().toString()
        : rounded.toStringAsFixed(1).replaceAll('.', ',');
  }

  static String stockValue(int value) {
    final digits = value.abs().toString();
    final result = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) result.write('.');
      result.write(digits[i]);
    }
    return result.toString();
  }

  static String spitStatus(int percent, int stored) =>
      'Spieß $percent %${stored > 0 ? ' · $stored auf Lager' : ''}';

  static String restockCost(String price, {required bool enough}) => enough
      ? 'Ein neuer Spieß kostet $price.'
      : 'Ein neuer Spieß kostet $price. Das Geld reicht nicht, der Lieferant nimmt deine ganze Kasse.';

  static String useStoredSpit(int stored, {int needed = 1}) => needed == 1
      ? 'Spieß von der Farm ($stored auf Lager)'
      : '$needed Spieße von der Farm ($stored auf Lager)';
  static String notEnoughStored(int stored, int needed) =>
      'Dichtes Fleisch braucht $needed Farm-Spieße, auf Lager sind $stored.';
  static String buySpit(String price) => 'Neuer Spieß ($price)';
}
