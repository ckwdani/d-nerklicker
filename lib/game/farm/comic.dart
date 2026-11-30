import 'package:material_ui/material_ui.dart';

const ink = Color(0xFF2B1B14);

Paint inkPaint(double width, [Color color = ink]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round
  ..color = color;

void comicPath(Canvas canvas, Path path, Color fill, double stroke) {
  canvas.drawPath(path, Paint()..color = fill);
  canvas.drawPath(path, inkPaint(stroke));
}

void comicRect(
  Canvas canvas,
  Rect rect,
  Color fill,
  double stroke, {
  double radius = 0,
}) => comicPath(
  canvas,
  Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius))),
  fill,
  stroke,
);

void comicCircle(
  Canvas canvas,
  Offset center,
  double radius,
  Color fill,
  double stroke,
) => comicPath(
  canvas,
  Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
  fill,
  stroke,
);

Color darker(Color color, [double amount = 0.25]) =>
    Color.lerp(color, const Color(0xFF000000), amount)!;

Color lighter(Color color, [double amount = 0.3]) =>
    Color.lerp(color, const Color(0xFFFFFFFF), amount)!;

double farmStroke(Size size) => size.width >= 640 ? 3 : 2;
