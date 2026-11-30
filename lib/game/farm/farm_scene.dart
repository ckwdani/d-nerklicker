import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'comic.dart';
import 'farm_house.dart';
import 'farm_layout.dart';

/// Flat, high-contrast comic ground; industrial stages replace grass with tile.
class ComicMeadowPainter extends CustomPainter {
  const ComicMeadowPainter(this.stage);

  final int stage;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    if (stage >= 3) {
      canvas.drawRect(rect, Paint()..color = const Color(0xFFB5B8B1));
      final joint = Paint()
        ..color = const Color(0x22000000)
        ..strokeWidth = 1;
      for (var x = 48.0; x < size.width; x += 48) {
        canvas.drawLine(
          Offset(x + 0.5, 0),
          Offset(x + 0.5, size.height),
          joint,
        );
      }
      for (var y = 48.0; y < size.height; y += 48) {
        canvas.drawLine(Offset(0, y + 0.5), Offset(size.width, y + 0.5), joint);
      }
    } else {
      canvas.drawRect(rect, Paint()..color = const Color(0xFF6CBB4E));
      final stripe = Paint()..color = const Color(0xFF64B247);
      for (var x = 0.0; x < size.width; x += 56) {
        canvas.drawRect(Rect.fromLTWH(x, 0, 28, size.height), stripe);
      }
      final tuft = Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF4E9B39);
      for (var y = 16.0; y < size.height; y += 64) {
        for (var x = 16.0; x < size.width; x += 64) {
          final o = Offset(x, y);
          canvas.drawLine(o, o + const Offset(-3, -6), tuft);
          canvas.drawLine(o, o + const Offset(0, -8), tuft);
          canvas.drawLine(o, o + const Offset(3, -6), tuft);
        }
      }
    }
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, 0.1),
          radius: 1,
          colors: [Color(0x00000000), Color(0x00000000), Color(0x55000000)],
          stops: [0, 0.6, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(ComicMeadowPainter old) => old.stage != stage;
}

class ComicFarmScenePainter extends CustomPainter {
  const ComicFarmScenePainter({
    required this.layout,
    required this.stage,
    required this.housings,
    required this.time,
  });

  final FarmLayout layout;
  final int stage, housings;
  final double time;

  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    final k = farmStroke(layout.size);
    paintFarmHouse(c, layout.house, stage, time, k);
    final pen = layout.pen;
    comicRect(
      c,
      pen,
      stage <= 1
          ? const Color(0xFF93CB5E)
          : stage == 2
          ? const Color(0xFFCDAE78)
          : const Color(0xFFA6A89F),
      k,
    );
    final metal = stage >= 3;
    final rail = metal ? const Color(0xFFD5DBDD) : const Color(0xFFC98E52);
    final post = metal ? const Color(0xFF8E979B) : const Color(0xFF8A5530);
    comicRect(
      c,
      Rect.fromLTRB(pen.right - 3 * k, pen.top, pen.right, pen.bottom),
      rail,
      k,
    );
    comicRect(
      c,
      Rect.fromLTRB(pen.left, pen.bottom - 3 * k, pen.right, pen.bottom),
      rail,
      k,
    );
    for (var x = pen.left; x <= pen.right; x += 44) {
      comicRect(
        c,
        Rect.fromCenter(
          center: Offset(x, pen.bottom - 1.5 * k),
          width: 5 * k,
          height: 5 * k,
        ),
        post,
        k,
        radius: k,
      );
    }
    paintStable(c, layout.stable, stage, housings.clamp(1, 12), time, k);
  }

  @override
  bool shouldRepaint(ComicFarmScenePainter old) =>
      old.stage != stage ||
      old.housings != housings ||
      old.time != time ||
      old.layout.size != layout.size;
}

void paintStable(Canvas c, Rect r, int stage, int bays, double time, double k) {
  final wall = stage <= 1
      ? const Color(0xFFD9503B)
      : stage == 2
      ? const Color(0xFFB65A3C)
      : const Color(0xFFBFC4C1);
  final roof = stage <= 1
      ? const Color(0xFF7E2F23)
      : stage == 2
      ? const Color(0xFF5C7A8A)
      : const Color(0xFF353B3E);
  final roofHeight = (r.height * 0.36).roundToDouble();
  final body = Rect.fromLTRB(r.left, r.top + roofHeight, r.right, r.bottom);
  comicRect(c, body, wall, k);
  final bayWidth = body.width / bays;
  for (var i = 0; i < bays; i++) {
    final x = (body.left + (i + 0.5) * bayWidth).roundToDouble();
    final width = math.min(bayWidth * 0.62, body.height * 0.65);
    final door = Rect.fromLTRB(
      x - width / 2,
      body.bottom - body.height * 0.7,
      x + width / 2,
      body.bottom,
    );
    comicRect(c, door, stage >= 3 ? const Color(0xFF7E878B) : darker(wall), k);
    if (stage < 3) {
      c.drawLine(
        door.topLeft,
        door.bottomRight,
        inkPaint(math.max(1, k / 2), const Color(0xFFFFF4E4)),
      );
      c.drawLine(
        door.topRight,
        door.bottomLeft,
        inkPaint(math.max(1, k / 2), const Color(0xFFFFF4E4)),
      );
    }
    if (i > 0) {
      c.drawLine(
        Offset(body.left + i * bayWidth, body.top),
        Offset(body.left + i * bayWidth, body.bottom),
        inkPaint(k * 2, darker(wall)),
      );
    }
  }
  final roofRect = Rect.fromLTRB(
    r.left,
    r.top,
    r.right + k,
    r.top + roofHeight + k,
  );
  comicRect(c, roofRect, roof, k);
  if (stage >= 3) {
    for (var i = 0; i < bays; i++) {
      final center = Offset(r.left + bayWidth * (i + 0.5), roofRect.center.dy);
      final radius = math.min(roofHeight * 0.38, bayWidth * 0.2);
      comicCircle(c, center, radius, const Color(0xFF55606A), k);
      final blade =
          Offset(math.cos(time * 6 + i), math.sin(time * 6 + i)) * radius * 0.7;
      c.drawLine(
        center + blade,
        center - blade,
        inkPaint(k, const Color(0xFFE2E6E4)),
      );
    }
  }
}
