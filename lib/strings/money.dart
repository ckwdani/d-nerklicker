/// Euro-Betrag im deutschen Format, z. B. 12,50 €.
String formatEuro(double v, {bool withSymbol = true}) {
  final cents = (v * 100).round();
  final abs = cents.abs();
  final euros = (abs ~/ 100).toString();
  final b = StringBuffer(cents < 0 ? '-' : '');
  for (var i = 0; i < euros.length; i++) {
    if (i > 0 && (euros.length - i) % 3 == 0) b.write('.');
    b.write(euros[i]);
  }
  b.write(',${(abs % 100).toString().padLeft(2, '0')}');
  if (withSymbol) b.write(' €');
  return b.toString();
}
