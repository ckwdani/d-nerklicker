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

  Float32List _pos = Float32List(0);
  Int32List _col = Int32List(0);
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final g = state.layout;
    if (g == null) return;
    if (background != null) canvas.drawPicture(background!);
    _drawSpit(canvas, g);
    if (state.config.cutterOwned) _drawCutter(canvas, g);
    _drawEffects(canvas, g);
    // Ab „Neue Fliesen“ ist die Fliege weg.
    if (!reduceMotion && state.config.renovation < 2) _drawFly(canvas);
    if (state.flicker > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color.fromRGBO(20, 15, 10, .18),
      );
    }
  }

  /// Der Gerät: Kasten links am Grill mit Arm und Klinge.
  void _drawCutter(Canvas c, ShopLayout g) {
    final s = state;
    final zone = g.skewerZone;
    const bw = 40.0, bh = 64.0;
    final bx = math.max(4.0, zone.left - bw - 6);
    final by = g.top + (g.bot - g.top) * 0.28;
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(bx, by, bw, bh),
      const Radius.circular(6),
    );
    // Arm: fährt beim Schnitt kurz an den Spieß und nach unten.
    final since = s.time - s.cutterLastCut;
    final swing = since < 0.35 ? math.sin(since / 0.35 * math.pi) : 0.0;
    final reach = s.spitEmpty
        ? g.cx - g.rt * 0.5
        : g.cx - s.spitRadiusAt(by + bh / 2);
    final armStart = Offset(bx + bw, by + bh * 0.35);
    final armEnd = Offset(
      armStart.dx + (reach - armStart.dx) * (0.55 + 0.45 * swing),
      armStart.dy + swing * 30,
    );
    c.drawLine(
      armStart,
      armEnd,
      Paint()
        ..color = const Color(0xFF5E6266)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    // Klinge
    c.drawPath(
      Path()
        ..moveTo(armEnd.dx - 3, armEnd.dy - 10)
        ..lineTo(armEnd.dx + 5, armEnd.dy - 6)
        ..lineTo(armEnd.dx + 5, armEnd.dy + 10)
        ..lineTo(armEnd.dx - 3, armEnd.dy + 6)
        ..close(),
      Paint()..color = const Color(0xFFE3E7EA),
    );
    c.drawRRect(
      box,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(bx, by),
          Offset(bx + bw, by),
          const [Color(0xFF9EA3A7), Color(0xFFD9DCDE), Color(0xFF7D8388)],
          const [0, .4, 1],
        ),
    );
    c.drawRRect(
      box,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF4B4F53),
    );
    // Lämpchen: grün beim Schneiden, sonst gelb
    c.drawCircle(
      Offset(bx + bw / 2, by + 12),
      5,
      Paint()
        ..color = since < 0.35
            ? const Color(0xFF7BD35A)
            : const Color(0xFFF0A23A),
    );
    // Fortschritt bis zum nächsten Schnitt
    final bar = Rect.fromLTWH(bx + 6, by + bh - 12, bw - 12, 5);
    c.drawRRect(
      RRect.fromRectAndRadius(bar, const Radius.circular(2)),
      Paint()..color = const Color(0xFF3A302A),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          bar.left,
          bar.top,
          bar.width * s.cutterProgress,
          bar.height,
        ),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF7BD35A),
    );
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

    // Fleisch: alle sichtbaren Segmente als ein Dreiecksnetz. Die Farben
    // sitzen an den Ecken und werden dazwischen weich überblendet, damit
    // Schnittkanten fließend statt kästchenförmig aussehen.
    final vd = Float32List(n * (rows + 1)), vn = Float32List(n * (rows + 1));
    for (var j = 0; j < n; j++) {
      final jl = (j - 1) % n;
      for (var k = 0; k <= rows; k++) {
        var d = 0.0, nz = 0.0, c = 0;
        for (final kk in [k - 1, k]) {
          if (kk < 0 || kk >= rows) continue;
          d += s.done[j * rows + kk] + s.done[jl * rows + kk];
          nz += s.noise[j * rows + kk] + s.noise[jl * rows + kk];
          c += 2;
        }
        vd[j * (rows + 1) + k] = d / c;
        vn[j * (rows + 1) + k] = nz / c;
      }
    }
    // Puffer wiederverwenden, damit pro Frame kaum Speicher anfällt.
    final cap = n * rows * 6;
    if (_col.length < cap) {
      _pos = Float32List(cap * 2);
      _col = Int32List(cap);
    }
    final pos = _pos, col = _col;
    var vc = 0;
    void corner(int j, int k, double ang, double r, double y) {
      final vi = (j % n) * (rows + 1) + k;
      pos[vc * 2] = cx + r * math.sin(ang);
      pos[vc * 2 + 1] = y + r * t * math.cos(ang);
      col[vc] = meatArgb(vd[vi], vn[vi], 0.5 + 0.5 * math.cos(ang));
      vc++;
    }

    final crusts = <Rect>[];
    final crustAlpha = <double>[];
    // Leerer Spieß: nur noch die Stange.
    final meatRows = s.spitEmpty ? 0 : rows;
    for (var k = 0; k < meatRows; k++) {
      final y0 = g.rowY(k, rows), y1 = g.rowY(k + 1, rows);
      final r0 = s.spitRadiusAt(y0), r1 = s.spitRadiusAt(y1);
      for (var j = 0; j < n; j++) {
        var a = wrapAngle(j * step + s.rot);
        var b = a + step;
        final m = a + step / 2;
        if (math.cos(m) < -0.1) continue;
        a = math.max(a, -math.pi / 2);
        b = math.min(b, math.pi / 2);
        if (b <= a) continue;
        // Zwei Dreiecke: (a,k) (b,k) (b,k+1) und (a,k) (b,k+1) (a,k+1)
        corner(j, k, a, r0, y0);
        corner(j + 1, k, b, r0, y0);
        corner(j + 1, k + 1, b, r1, y1);
        corner(j, k, a, r0, y0);
        corner(j + 1, k + 1, b, r1, y1);
        corner(j, k + 1, a, r1, y1);
        // Kruste: kleine dunkle Röststellen
        final id = j * rows + k, d = s.done[id];
        if (d > 0.75 && s.noise[id] > 0.55 && (id * 7919) % 5 == 0) {
          final rm = (r0 + r1) / 2, am = (a + b) / 2;
          final xm = cx + rm * math.sin(am),
              ym = (y0 + y1) / 2 + rm * t * math.cos(am);
          crusts.add(
            Rect.fromCenter(center: Offset(xm, ym), width: 4, height: 2.2),
          );
          crustAlpha.add(0.35 * (0.5 + 0.5 * math.cos(am)) * (d - 0.75) * 4);
        }
      }
    }
    if (vc > 0) {
      final v = ui.Vertices.raw(
        ui.VertexMode.triangles,
        Float32List.sublistView(pos, 0, vc * 2),
        colors: Int32List.sublistView(col, 0, vc),
      );
      c.drawVertices(v, BlendMode.dst, Paint());
      v.dispose();
    }
    for (var i = 0; i < crusts.length; i++) {
      c.drawOval(
        crusts[i],
        p..color = Color.fromRGBO(60, 28, 10, crustAlpha[i].clamp(0.0, 1.0)),
      );
    }

    // Fleischschichten
    final layer = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color.fromRGBO(70, 35, 15, .22);
    for (var k = 3; k < meatRows; k += 4) {
      final y1 = g.rowY(k + 1, rows), r1 = s.spitRadiusAt(y1);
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
    final rTop = g.rt * s.meatScale;
    if (rTop > 0) {
      _ellipse(
        c,
        cx,
        g.top,
        rTop,
        rTop * t,
        p..color = const Color(0xFF7A4A26),
      );
    }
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
    final crustPaint = Paint();
    final fiberPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.6;
    final shadow = Paint()..color = const Color.fromRGBO(40, 20, 8, .35);
    for (final sh in s.shavings) {
      if (sh.alpha <= 0) continue;
      c.save();
      c.translate(sh.x, sh.y);
      c.rotate(sh.rot);
      c.scale(sh.scale);
      if (sh.landed) {
        c.save();
        c.translate(0.8, 1.2);
        c.drawPath(
          sh.outline,
          shadow..color = shadow.color.withValues(alpha: .35 * sh.alpha),
        );
        c.restore();
      }
      c.drawPath(
        sh.outline,
        crustPaint..color = sh.crust.withValues(alpha: sh.alpha),
      );
      c.drawPath(
        sh.fiber,
        fiberPaint..color = sh.inner.withValues(alpha: sh.alpha),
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
      if (s.time < f.startAt) {
        // Wird gerade in der Schale aus den Spänen gerollt.
        final k = 1 - (f.startAt - s.time) / GameState.collectDuration;
        if (k > 0) _drawDurum(c, f.x, f.y, 1.3 * k, 0);
        continue;
      }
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
