abstract final class FarmText {
  static String trucks(
    int waiting,
    double rate,
    double cost, {
    required bool running,
  }) => running
      ? '$waiting warten · ${rate.toStringAsFixed(0)}/s · ${cost.toStringAsFixed(2)} €/s'
      : '$waiting warten · Trucks stehen: kein Spielgeld';

  /// Namen der Optikstufen, Index = `GameConfig.farmIndustryStage`.
  static const List<String> industryStageNames = [
    'Bauernhof',
    'Hof mit Stallungen',
    'Großstall',
    'Mastbetrieb',
    'Fleischfabrik',
  ];

  static String stageName(int stage) =>
      industryStageNames[stage.clamp(0, industryStageNames.length - 1)];

  static String animals(int count, int capacity) => '$count / $capacity Tiere';

  static String status(int animals, int capacity, {required bool waiting}) {
    final herd = '$animals von $capacity Tieren';
    return waiting
        ? 'Farm: $herd, ein Tier wartet, das Tor ist voll'
        : 'Farm: $herd, das nächste Tier läuft bald zum Tor';
  }

  static String countdown(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  static const waiting = 'Tor voll';

  static const gateSign = 'DÖNER-TOR';
  static const gateSpit = 'Dönerspieß, antippen zum Einsammeln';
  static const gateCollect = 'Spieße antippen!';
  static const gateBusy = 'Tier im Tor …';
  static const gateIdle = 'Wartet auf Tiere';
}
