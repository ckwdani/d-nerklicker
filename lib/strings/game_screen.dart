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

  /// Namen der Gammelstufen (siehe GameState.gammelStage).
  static const gammelStages = [
    'frisch',
    'angegammelt',
    'gammlig',
    'lebt schon',
  ];

  static String spitStatus(int percent, int stored, {int gammelStage = 0}) =>
      'Spieß $percent %'
      '${gammelStage > 0 ? ' · ${gammelStages[gammelStage]}' : ''}'
      '${stored > 0 ? ' · $stored auf Lager' : ''}';

  static String restockCost(
    String price, {
    required bool enough,
    String? cash,
  }) {
    if (enough) return 'Ein neuer Spieß kostet $price.';
    if (cash == null) {
      return 'Frisch kostet $price. Der Lieferant schenkt dir einen. '
          'Das sagt eigentlich alles.';
    }
    return 'Frisch kostet $price. Für deine $cash hat der Lieferant nur was '
        'von hinten aus der Kühlung. Riecht man schon.';
  }

  static String gammelGrade(int percent, int stage) =>
      'Gammelgrad $percent % · ${gammelStages[stage]}';
  static const gammelWarning =
      'Kunden merken das: weniger Zufriedenheit pro Dürüm';

  static String useStoredSpit(int stored) =>
      'Spieß von der Farm ($stored auf Lager)';
  static String buySpit(String price) => 'Neuer Spieß ($price)';
  static String buyGammelSpit(String price, {bool free = false}) =>
      free ? 'Gammelspieß gratis ($price)' : 'Gammelspieß nehmen ($price)';
}
