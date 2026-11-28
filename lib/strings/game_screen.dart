abstract final class GameScreenStrings {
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

  static String spitStatus(int percent, int stored, {bool compact = false}) =>
      compact
      ? '$percent %${stored > 0 ? ' · $stored' : ''}'
      : 'Spieß $percent %${stored > 0 ? ' · $stored auf Lager' : ''}';

  static String restockCost(String price, {required bool enough}) => enough
      ? 'Ein neuer Spieß kostet $price.'
      : 'Ein neuer Spieß kostet $price. Das Geld reicht nicht, der Lieferant nimmt deine ganze Kasse.';

  static String useStoredSpit(int stored) =>
      'Spieß von der Farm ($stored auf Lager)';
  static String buySpit(String price) => 'Neuer Spieß ($price)';

  static String cutterStatus(int percent, {required bool compact}) =>
      percent <= 0
      ? (compact ? 'leer' : 'Gerät leer')
      : (compact ? '$percent %' : 'Gerät $percent %');
  static const cutterSpitFromStock = 'Spieß vom Lager';
  static String cutterSpitBuy(String price) => 'Neuer Spieß ($price)';
  static const cutterSpitSemantics =
      'Der Spieß des Geräts ist leer. Neuen Spieß einsetzen.';
}
