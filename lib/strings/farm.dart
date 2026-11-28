abstract final class FarmText {
  static const collect = 'Abholen!';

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

  static String status(int ready, int animals, int capacity) {
    final herd = '$animals von $capacity Tieren';
    return ready > 0
        ? 'Farm: $ready ${ready == 1 ? 'Spieß' : 'Spieße'} fertig, $herd, '
              'antippen zum Einsammeln'
        : 'Farm: $herd, der nächste Spieß wächst noch';
  }

  static String countdown(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
