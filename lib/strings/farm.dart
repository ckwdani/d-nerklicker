abstract final class FarmText {
  static const collect = 'Abholen!';

  static String status(int number, int ready) => ready > 0
      ? 'Farm $number: $ready ${ready == 1 ? 'Spieß' : 'Spieße'} fertig, antippen zum Einsammeln'
      : 'Farm $number: wächst noch';

  static String countdown(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
