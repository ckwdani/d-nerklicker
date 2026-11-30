import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../strings/farm.dart';
import 'comic.dart';

/// Farmhouse remains the largest landmark at every industry stage.
void paintFarmHouse(Canvas c, Rect box, int stage, double time, double k) {
  final scale = math.min(box.width / 100, box.height / 64);
  final ox = box.center.dx - 50 * scale;
  final oy = box.bottom - 64 * scale;
  double x(double n) => (ox + n * scale).roundToDouble();
  double y(double n) => (oy + n * scale).roundToDouble();
  Rect r(double l, double t, double right, double bottom) =>
      Rect.fromLTRB(x(l), y(t), x(right), y(bottom));
  final wall = [
    const Color(0xFFF6E6C6),
    const Color(0xFFF5D47C),
    const Color(0xFFDCE7EC),
    const Color(0xFFC8CBC6),
    const Color(0xFFA9AEAA),
  ][stage.clamp(0, 4)];
  final roof = [
    const Color(0xFFC8432F),
    const Color(0xFFB53A2B),
    const Color(0xFF5C7A8A),
    const Color(0xFF4A5257),
    const Color(0xFF353B3E),
  ][stage.clamp(0, 4)];
  final trim = stage >= 3 ? const Color(0xFFE6E8E4) : const Color(0xFFFFFBF2);
  c.drawOval(r(9, 60, 91, 66), Paint()..color = const Color(0x40000000));
  comicRect(c, r(66, stage == 4 ? -2 : 9, 73, 24), const Color(0xFFB0563E), k);
  for (var i = 0; i < 3; i++) {
    final t = (time * 0.25 + i / 3) % 1;
    comicCircle(
      c,
      Offset(x(69 + 4 * t), y(8 - 7 * t)),
      scale * (1.4 + t),
      stage == 4
          ? Color.fromRGBO(110, 108, 104, 0.7 * (1 - t))
          : Color.fromRGBO(255, 255, 255, 0.8 * (1 - t)),
      k * 0.4,
    );
  }
  final facade = Path()
    ..moveTo(x(20), y(60))
    ..lineTo(x(20), y(31))
    ..lineTo(x(50), y(8))
    ..lineTo(x(80), y(31))
    ..lineTo(x(80), y(60))
    ..close();
  comicPath(c, facade, wall, k);
  c.save();
  c.clipPath(facade);
  for (var v = 14.0; v < 61; v += 3) {
    c.drawLine(
      Offset(x(19), y(v)),
      Offset(x(81), y(v)),
      inkPaint(math.max(1, k / 2), darker(wall, 0.12)),
    );
  }
  c.restore();
  final roofPath = Path()
    ..moveTo(x(14), y(31))
    ..lineTo(x(50), y(3))
    ..lineTo(x(86), y(31))
    ..lineTo(x(80), y(31))
    ..lineTo(x(50), y(8))
    ..lineTo(x(20), y(31))
    ..close();
  comicPath(c, roofPath, roof, k);
  for (final left in [25.0, 66.0]) {
    final win = r(left, 34, left + 9, 43);
    if (stage < 3) {
      comicRect(
        c,
        r(left - 4, 34, left - 1, 43),
        stage == 0 ? const Color(0xFF2F8150) : const Color(0xFF2F6E9E),
        k,
      );
      comicRect(
        c,
        r(left + 10, 34, left + 13, 43),
        stage == 0 ? const Color(0xFF2F8150) : const Color(0xFF2F6E9E),
        k,
      );
    }
    comicRect(c, win, const Color(0xFF8ECFEA), k);
    c.drawLine(win.topCenter, win.bottomCenter, inkPaint(k, trim));
    c.drawLine(win.centerLeft, win.centerRight, inkPaint(k, trim));
    if (stage < 3) {
      comicRect(c, r(left - 2, 43, left + 11, 45), const Color(0xFF8A5532), k);
      for (var j = 0; j < 3; j++) {
        comicCircle(
          c,
          Offset(x(left + 1 + j * 3), y(42)),
          math.max(2, scale * 1.2),
          j.isEven ? const Color(0xFFFF6F91) : const Color(0xFFFFD34D),
          1,
        );
      }
    }
  }
  comicCircle(c, Offset(x(50), y(21)), scale * 3.6, const Color(0xFF8ECFEA), k);
  comicRect(c, r(39, 35, 61, 42), const Color(0xFF3B2A20), k, radius: k);
  final sign = TextPainter(
    text: TextSpan(
      text: FarmText.houseSign(stage),
      style: TextStyle(
        fontSize: (scale * 3.4).clamp(6.0, 18.0),
        fontWeight: FontWeight.w900,
        color: const Color(0xFFFFD34D),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: x(61) - x(39) - 2 * k);
  sign.paint(c, Offset(x(50) - sign.width / 2, y(38.5) - sign.height / 2));
  comicRect(c, r(20, 45, 80, 48), roof, k);
  for (final left in [21.0, 35.0, 63.0, 77.0]) {
    comicRect(c, r(left, 48, left + 2, 60), trim, k);
  }
  comicRect(
    c,
    r(45, 49, 55, 60),
    stage >= 3 ? const Color(0xFF55606A) : const Color(0xFF8A4326),
    k,
  );
  comicRect(c, r(18, 59, 82, 62), const Color(0xFF9C9488), k);
  comicRect(c, r(42, 62, 58, 64), const Color(0xFFBDB5A8), k);
}
