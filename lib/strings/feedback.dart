import 'money.dart';

abstract final class FeedbackText {
  static const tooRaw = 'Zu roh!';
  static const tooShort = 'Länger ziehen!';
  static const bigCut = 'Viel Fleisch!';
  static const cutterRaw = 'Gerät: Zu roh!';
  static const cutterShort = 'Gerät: Zu wenig!';
  static const restocked = 'Einkäufer: neuer Spieß';

  static String portions(int count) => '+$count Dürüm';
  static String cutterResult(int count, {required bool big}) =>
      big ? 'Gerät: Viel Fleisch! +$count' : 'Gerät: ${portions(count)}';
  static String sale(double price) => '+${formatEuro(price)}';
}
