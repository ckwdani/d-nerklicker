abstract final class FarmText {
  static String status(int number, {required bool waiting}) => waiting
      ? 'Farm $number: Tier wartet, das Tor ist voll'
      : 'Farm $number: nächstes Tier läuft bald zum Tor';

  static String countdown(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  static const waiting = 'Tor voll';

  static const gateSign = 'DÖNER-TOR';
  static const gateSpit = 'Dönerspieß, antippen zum Einsammeln';
  static const gateCollect = 'Spieße antippen!';
  static const gateBusy = 'Tier im Tor …';
  static const gateIdle = 'Wartet auf Tiere';
}
