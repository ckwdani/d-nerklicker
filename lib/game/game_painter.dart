import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'game_state.dart';

/// Zeichnet Hintergrund, Spieß und alle Effekte eines Frames.
class GamePainter extends CustomPainter {
  GamePainter({
    required this.state,
    required this.background,
    required this.reduceMotion,
    required Listenable super.repaint,
  });

  final GameState state;
  final ui.Picture? background;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final g = state.layout;
    if (g == null) return;
    if (background != null) canvas.drawPicture(background!);
    _drawSpit(canvas, g);
    _drawEffects(canvas, g);
    if (!reduceMotion) _drawFly(canvas);
    if (state.flicker > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color.fromRGBO(20, 15, 10, .18),
      );
    }
  }

  void _drawSpit(Canvas c, ShopLayout g) {
    final s = state;
    final n = s.cols, rows = s.rows, cx = g.cx, t = g.t, step = tau / n;
    final time = s.time;

    // Grillglut
    final glow =
        0.85 + 0.15 * math.sin(time * 3.1) + 0.05 * math.sin(time * 11);
    final glowA = (0.9 * glow).clamp(0.0, 1.0);
    final glowPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(cx - g.rt * 1.25, 0),
        Offset(cx + g.rt * 1.25, 0),
        [
          Color.fromRGBO(255, 120, 30, glowA),
          const Color.fromRGBO(255, 200, 80, .6),
          Color.fromRGBO(255, 120, 30, glowA),
        ],
        const [0, .5, 1],
      );
    for (var i = 0; i < 6; i++) {
      final y = g.top + (g.bot - g.top) * (i + 0.5) / 6;
      c.drawRect(
        Rect.fromLTWH(cx - g.rt * 1.22, y - 5, g.rt * 2.44, 10),
        glowPaint,
      );
    }

    // Spießstange und untere Platte
    final p = Paint();
    c.drawRect(
      Rect.fromLTWH(cx - 4, g.top - g.rt * 0.45, 8, g.bot - g.top + g.rt * 0.6),
      p..color = const Color(0xFF9AA0A4),
    );
    _ellipse(
      c,
      cx,
      g.bot + g.rb * t + 4,
      g.rb * 1.25,
      g.rb * 1.25 * t + 3,
      p..color = const Color(0xFF7D8286),
    );
    _ellipse(
      c,
      cx,
      g.bot + g.rb * t,
      g.rb * 1.22,
      g.rb * 1.22 * t + 2,
      p..color = const Color(0xFFB5BABD),
    );

    // Fleisch: alle sichtbaren Segmente als ein Dreiecksnetz
    final pos = <double>[];
    final col = <int>[];
    void quad(Offset a, Offset b, Offset cc, Offset d, int argb) {
      pos.addAll([
        a.dx,
        a.dy,
        b.dx,
        b.dy,
        cc.dx,
        cc.dy,
        a.dx,
        a.dy,
        cc.dx,
        cc.dy,
        d.dx,
        d.dy,
      ]);
      for (var i = 0; i < 6; i++) {
        col.add(argb);
      }
    }

    final crusts = <Rect>[];
    final crustAlpha = <double>[];
    for (var k = 0; k < rows; k++) {
      final y0 = g.rowY(k, rows), y1 = g.rowY(k + 1, rows);
      final r0 = g.radiusAt(y0), r1 = g.radiusAt(y1);
      for (var j = 0; j < n; j++) {
        var a = wrapAngle(j * step + s.rot);
        var b = a + step;
        final m = a + step / 2;
        if (math.cos(m) < -0.1) continue;
        a = math.max(a, -math.pi / 2);
        b = math.min(b, math.pi / 2);
        if (b <= a) continue;
        final id = j * rows + k, d = s.done[id];
        final light = 0.5 + 0.5 * math.cos(m);
        final color = meatColor(d, s.noise[id], light);
        quad(
          Offset(cx + r0 * math.sin(a), y0 + r0 * t * math.cos(a)),
          Offset(cx + r0 * math.sin(b), y0 + r0 * t * math.cos(b)),
          Offset(cx + r1 * math.sin(b), y1 + r1 * t * math.cos(b)),
          Offset(cx + r1 * math.sin(a), y1 + r1 * t * math.cos(a)),
          color.toARGB32(),
        );
        // Kruste
        if (d > 0.75 && s.noise[id] > 0.55 && (id * 7919) % 5 == 0) {
          final rm = (r0 + r1) / 2, am = (a + b) / 2;
          final xm = cx + rm * math.sin(am),
              ym = (y0 + y1) / 2 + rm * t * math.cos(am);
          crusts.add(Rect.fromLTWH(xm - 1.5, ym - 1, 3, 2));
          crustAlpha.add(0.35 * light);
        }
      }
    }
    if (pos.isNotEmpty) {
      final v = ui.Vertices.raw(
        ui.VertexMode.triangles,
        Float32List.fromList(pos),
        colors: Int32List.fromList(col),
      );
      c.drawVertices(v, BlendMode.dst, Paint());
      v.dispose();
    }
    for (var i = 0; i < crusts.length; i++) {
      c.drawRect(
        crusts[i],
        p..color = Color.fromRGBO(60, 28, 10, crustAlpha[i]),
      );
    }

    // Fleischschichten
    final layer = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color.fromRGBO(70, 35, 15, .22);
    for (var k = 2; k < rows; k += 3) {
      final y1 = g.rowY(k + 1, rows), r1 = g.radiusAt(y1);
      c.drawArc(
        Rect.fromCenter(
          center: Offset(cx, y1),
          width: r1 * 2,
          height: r1 * t * 2,
        ),
        0,
        math.pi,
        false,
        layer,
      );
    }

    // Randlicht vom Grill
    for (final side in [-1.0, 1.0]) {
      final x0 = cx + side * g.rt * 0.7, x1 = cx + side * g.rt * 1.05;
      c.drawRect(
        Rect.fromLTWH(
          side < 0 ? cx - g.rt * 1.05 : cx + g.rt * 0.7,
          g.top,
          g.rt * 0.35,
          g.bot - g.top,
        ),
        Paint()
          ..shader = ui.Gradient.linear(Offset(x0, 0), Offset(x1, 0), [
            const Color.fromRGBO(255, 140, 40, 0),
            Color.fromRGBO(255, 140, 40, (0.35 * glow).clamp(0.0, 1.0)),
          ]),
      );
    }

    // Oberseite und obere Platte
    _ellipse(c, cx, g.top, g.rt, g.rt * t, p..color = const Color(0xFF7A4A26));
    _ellipse(
      c,
      cx,
      g.top - 3,
      g.rt * 0.55,
      g.rt * 0.55 * t,
      p..color = const Color(0xFFB5BABD),
    );
    c.drawRect(
      Rect.fromLTWH(cx - 4, g.top - g.rt * 0.45, 8, g.rt * 0.42),
      p..color = const Color(0xFF9AA0A4),
    );
  }

  void _drawEffects(Canvas c, ShopLayout g) {
    final s = state;
    // Fleischspäne
    for (final pt in s.particles) {
      final a = math.min(1.0, pt.life);
      c.save();
      c.translate(pt.x, pt.y);
      c.rotate(pt.rot);
      c.drawRect(
        const Rect.fromLTWH(-5, -1.5, 10, 3),
        Paint()..color = pt.color.withValues(alpha: a),
      );
      c.restore();
    }

    // Messerspur
    if (s.trail.length > 1) {
      final path = Path()..moveTo(s.trail.first.p.dx, s.trail.first.p.dy);
      for (final tp in s.trail.skip(1)) {
        path.lineTo(tp.p.dx, tp.p.dy);
      }
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = const Color.fromRGBO(235, 240, 245, .85),
      );
    }

    // Schwebetexte
    for (final f in s.floats) {
      final a = (1 - f.t).clamp(0.0, 1.0);
      final y = f.y - f.t * 50;
      _floatText(
        c,
        f.text,
        Offset(f.x + 2, y + 2),
        const Color(0xFF1B1512).withValues(alpha: a),
      );
      _floatText(c, f.text, Offset(f.x, y), f.color.withValues(alpha: a));
    }

    // Dürüm fliegt zum Zähler
    final target = s.counterTarget ?? Offset(g.size.width / 2, 40);
    for (final f in s.flyers) {
      final t = f.t, e = t * t * (3 - 2 * t);
      final x = f.x + (target.dx - f.x) * e;
      final y = f.y + (target.dy - f.y) * e - math.sin(t * math.pi) * 80;
      _drawDurum(c, x, y, 1.3 - 0.5 * t, math.sin(t * 6) * 0.4);
    }
  }

  void _drawFly(Canvas c) {
    final f = state.flyPosition();
    _ellipse(c, f.dx, f.dy, 3, 2.2, Paint()..color = const Color(0xFF1A1A1A));
    final wing = Paint()..color = const Color.fromRGBO(220, 230, 240, .6);
    final w = math.sin(state.time * 60) * 1.5;
    _ellipse(c, f.dx - 2, f.dy - 2 - w, 2.5, 1.5, wing);
    _ellipse(c, f.dx + 2, f.dy - 2 - w, 2.5, 1.5, wing);
  }

  @override
  bool shouldRepaint(GamePainter old) =>
      old.background != background || old.reduceMotion != reduceMotion;
}

void _ellipse(Canvas c, double x, double y, double rx, double ry, Paint p) {
  c.drawOval(
    Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
    p,
  );
}

void _floatText(Canvas c, String s, Offset center, Color color) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: color),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, center - Offset(tp.width / 2, tp.height * 0.75));
  tp.dispose();
}

/// Kleiner Dürüm in Alufolie.
void _drawDurum(Canvas c, double x, double y, double scale, double angle) {
  c.save();
  c.translate(x, y);
  c.rotate(angle);
  c.scale(scale);
  final p = Paint();
  c.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-9, -22, 18, 44),
      const Radius.circular(8),
    ),
    p..color = const Color(0xFFE9C98F),
  );
  p.color = const Color(0xFF6FAE3C);
  c.drawCircle(const Offset(-3, -20), 4, p);
  c.drawCircle(const Offset(4, -21), 3.5, p);
  c.drawCircle(const Offset(1, -23), 3, p..color = const Color(0xFFC9332A));
  c.drawRect(
    const Rect.fromLTWH(-10, 4, 20, 19),
    p..color = const Color(0xFFCFD3D6),
  );
  c.drawRect(
    const Rect.fromLTWH(-10, 4, 20, 3),
    p..color = const Color(0xFFA9AEB2),
  );
  c.restore();
}
