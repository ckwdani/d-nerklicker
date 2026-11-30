/// Kleine Helfer für den Comic-Look der Farm: kräftige Flächen mit dicker,
/// dunkler Kontur und weißen Glanzlichtern.
library;

import 'package:material_ui/material_ui.dart';

/// Konturfarbe: fast schwarzes Braun, wie Tusche.
const Color ink = Color(0xFF2B1B14);

/// Tusche-Pinsel mit runden Enden.
Paint inkPaint(double width, [Color color = ink]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round
  ..color = color;

/// Fläche füllen und mit Tusche umranden.
void comicPath(Canvas c, Path p, Color fill, double stroke) {
  c.drawPath(p, Paint()..color = fill);
  c.drawPath(p, inkPaint(stroke));
}

void comicRect(
  Canvas c,
  Rect r,
  Color fill,
  double stroke, {
  double radius = 0,
}) => comicPath(
  c,
  Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(radius))),
  fill,
  stroke,
);

void comicOval(Canvas c, Rect r, Color fill, double stroke) =>
    comicPath(c, Path()..addOval(r), fill, stroke);

void comicCircle(Canvas c, Offset o, double r, Color fill, double stroke) =>
    comicOval(c, Rect.fromCircle(center: o, radius: r), fill, stroke);

/// Weicher Schatten unter einem Gegenstand.
void groundShadow(Canvas c, Rect r) =>
    c.drawOval(r, Paint()..color = const Color(0x40000000));

/// Glanzlicht: kurzer, weißer Strich.
void shine(Canvas c, Offset a, Offset b, double width, [double alpha = 0.7]) =>
    c.drawLine(a, b, inkPaint(width, Color.fromRGBO(255, 255, 255, alpha)));

/// Dunklere Variante einer Farbe für Schattenseiten.
Color darker(Color c, [double k = 0.25]) =>
    Color.lerp(c, const Color(0xFF000000), k)!;

/// Hellere Variante einer Farbe für Lichtkanten.
Color lighter(Color c, [double k = 0.3]) =>
    Color.lerp(c, const Color(0xFFFFFFFF), k)!;

/// Konturbreite der Farm in Pixeln: überall gleich, damit alles aus einem
/// Guss wirkt.
double farmStroke(Size s) => s.width >= 640 ? 3 : 2;
