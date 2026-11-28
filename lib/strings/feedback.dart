import 'money.dart';

abstract final class FeedbackText {
  static const tooRaw = 'Zu roh!';
  static const tooShort = 'Länger ziehen!';
  static const bigCut = 'Viel Fleisch!';
  static const cutterRaw = 'Gerät: Zu roh!';
  static const cutterShort = 'Gerät: Zu wenig!';
  static const restocked = 'Einkäufer: neuer Spieß';
  static const gammel = 'Gammelig!';

  /// Sprüche beim Schnitt von Gammelfleisch je Gammelstufe (1..3).
  static const gammelLines = [
    ['Gammelig!'],
    ['Riecht komisch …', 'Schmeckt … interessant'],
    ['Igitt!', 'Grün ist auch Gemüse'],
    ['Bio-Schimmel!', 'Der Kunde würgt', 'Lebensmittelkontrolle!?'],
  ];

  static String gammelCut(int stage, int seed) {
    final lines = gammelLines[stage.clamp(0, gammelLines.length - 1)];
    return lines[seed % lines.length];
  }

  static String portions(int count) => '+$count Dürüm';
  static String cutterResult(int count, {required bool big}) =>
      big ? 'Gerät: Viel Fleisch! +$count' : 'Gerät: ${portions(count)}';
  static String cutterGammel(int count, int stage) =>
      stage >= 2 ? 'Gerät: Igitt! +$count' : 'Gerät: Riecht komisch +$count';
  static String sale(double price) => '+${formatEuro(price)}';
}
