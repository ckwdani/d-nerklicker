import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'package:flutter/rendering.dart';

import 'game_state.dart';

const _ink = Color(0xFF392922);
const _cream = Color(0xFFFFE8B6);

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
    if (state.shownRot > 0 && state.shownMeatScale > 0) {
      _drawGammel(canvas, g);
    }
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

  /// Der Gerät: Motor und senkrechte Führung mit einem Messerschlitten.
  void _drawCutter(Canvas c, ShopLayout g) {
    final s = state;
    final height = g.bot - g.top;
    final top = g.top + height * 0.1;
    final bottom = g.bot - height * 0.1;
    final railX = math.max(21.0, g.skewerZone.left - 18);
    final angle = (reduceMotion ? 0.0 : s.cutterMotionPhase) * tau;
    final stroke = (1 - math.cos(angle)) / 2;
    final y = top + (bottom - top) * stroke;
    final reach = s.shownMeatScale == 0
        ? railX + 20
        : g.cx - g.radiusAt(y) * s.shownMeatScale * 0.87;
    final lift = math.max(0.0, -math.sin(angle)) * 9;
    final bladeX = math.max(railX + 18, reach - lift);
    final paint = Paint();

    RRect rounded(Rect rect, double radius) =>
        RRect.fromRectAndRadius(rect, Radius.circular(radius));

    final rail = Rect.fromLTRB(railX - 7, top - 12, railX + 7, bottom + 12);
    c.drawRRect(rounded(rail, 4), paint..color = _ink);
    c.drawRRect(
      rounded(rail.deflate(3), 2),
      paint..color = const Color(0xFFADA58D),
    );
    c.drawRect(
      Rect.fromLTWH(railX - 1, rail.top + 4, 2, rail.height - 8),
      paint..color = const Color(0xFF3C4247),
    );
    c.drawRRect(
      rounded(
        Rect.fromCenter(
          center: Offset(railX, bottom + 13),
          width: 28,
          height: 12,
        ),
        3,
      ),
      paint..color = const Color(0xFF535B60),
    );

    final arm = Rect.fromLTRB(railX, y - 4, bladeX, y + 4);
    c.drawRRect(rounded(arm, 3), paint..color = const Color(0xFF474E54));
    c.drawRect(
      Rect.fromLTRB(arm.left, y - 3, arm.right, y - 1),
      paint..color = const Color(0xFFACB4B8),
    );
    final blade = Path()
      ..moveTo(bladeX - 5, y - 9)
      ..lineTo(bladeX + 5, y - 7)
      ..lineTo(bladeX + 5, y + 5)
      ..lineTo(bladeX + 1, y + 11)
      ..lineTo(bladeX - 5, y + 7)
      ..close();
    c.drawPath(blade, paint..color = _cream);
    c.drawPath(
      blade,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = _ink,
    );
    final carriage = Rect.fromCenter(
      center: Offset(railX, y),
      width: 24,
      height: 24,
    );
    c.drawRRect(rounded(carriage, 4), paint..color = _ink);
    c.drawRRect(
      rounded(carriage.deflate(2), 3),
      paint..color = const Color(0xFFCA7851),
    );
    c.drawCircle(Offset(railX, y), 3, paint..color = const Color(0xFF3C4247));

    final motor = Rect.fromCenter(
      center: Offset(railX, top - 16),
      width: 34,
      height: 25,
    );
    c.drawRRect(rounded(motor, 5), paint..color = _ink);
    c.drawRRect(
      rounded(motor.deflate(2), 4),
      paint..color = const Color(0xFFE5AF73),
    );
    for (var i = 0; i < 3; i++) {
      c.drawRect(
        Rect.fromLTWH(motor.left + 6, motor.top + 7 + i * 4, 12, 2),
        paint..color = const Color(0xFF586369),
      );
    }
    c.drawCircle(
      Offset(motor.right - 9, motor.center.dy),
      3.5,
      paint
        ..color = s.spitEmpty
            ? const Color(0xFFF0A23A)
            : const Color(0xFF7BD35A),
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
      p..color = _ink,
    );
    _ellipse(
      c,
      cx,
      g.bot + g.rb * t,
      g.rb * 1.22,
      g.rb * 1.22 * t + 2,
      p..color = const Color(0xFFC5BAA2),
    );

    // Fleisch: alle sichtbaren Segmente als ein Dreiecksnetz. Die Farben
    // sitzen an den Ecken und werden dazwischen weich überblendet, damit
    // Schnittkanten fließend statt kästchenförmig aussehen.
    final rot = s.shownMeatScale > 0 ? s.shownRot : 0.0;
    final vd = Float32List(n * (rows + 1)), vn = Float32List(n * (rows + 1));
    final vb = Float32List(rot > 0 ? n * (rows + 1) : 0);
    for (var j = 0; j < n; j++) {
      final jl = (j - 1) % n;
      for (var k = 0; k <= rows; k++) {
        var d = 0.0, nz = 0.0, bl = 0.0, c = 0;
        for (final kk in [k - 1, k]) {
          if (kk < 0 || kk >= rows) continue;
          d += s.done[j * rows + kk] + s.done[jl * rows + kk];
          nz += s.noise[j * rows + kk] + s.noise[jl * rows + kk];
          if (rot > 0) {
            bl += s.rotBlob[j * rows + kk] + s.rotBlob[jl * rows + kk];
          }
          c += 2;
        }
        vd[j * (rows + 1) + k] = d / c;
        vn[j * (rows + 1) + k] = nz / c;
        if (rot > 0) vb[j * (rows + 1) + k] = bl / c;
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
      final light = ang > 0.68 ? 0.69 : (ang < -0.85 ? 0.86 : 1.08);
      col[vc] = rot > 0
          ? meatArgb(vd[vi], vn[vi], light, rot, vb[vi])
          : meatArgb(vd[vi], vn[vi], light);
      vc++;
    }

    final hatches = Path();
    // Schimmel: heller Hof und ab 0,5 ein dunkler Kern, je Segment gewürfelt.
    final moldHalo = Path(), moldCore = Path();
    final moldDensity = rot < 0.15
        ? 0.0
        : 0.022 * math.pow((rot - 0.15) / 0.85, 1.1) + 0.004;
    // Leerer Spieß: nur noch die Stange.
    final scale = s.shownMeatScale;
    final meatRows = scale == 0 ? 0 : rows;
    for (var k = 0; k < meatRows; k++) {
      final y0 = g.rowY(k, rows), y1 = g.rowY(k + 1, rows);
      final r0 = g.radiusAt(y0) * scale, r1 = g.radiusAt(y1) * scale;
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
        if (moldDensity > 0) {
          final am = (a + b) / 2;
          final face = math.cos(am);
          if (face > 0.15 &&
              _hash(id, 0) < moldDensity * (0.3 + 1.6 * s.rotBlob[id])) {
            final rm = (r0 + r1) / 2;
            final xm = cx + rm * math.sin(am),
                ym = (y0 + y1) / 2 + rm * t * face;
            final size = (1.8 + 4.5 * rot) * (0.45 + 0.55 * _hash(id, 1));
            final sq = 0.1 + 0.9 * face;
            void blot(Path path, double sz) {
              path
                ..addOval(
                  Rect.fromCenter(
                    center: Offset(xm, ym),
                    width: (sz * sq + 0.6) * 2,
                    height: sz * 1.5,
                  ),
                )
                ..addOval(
                  Rect.fromCenter(
                    center: Offset(xm + 0.6 * sz * sq, ym + 0.3 * sz),
                    width: sz * sq + 0.6,
                    height: sz * 0.75,
                  ),
                );
            }

            blot(moldHalo, size);
            if (rot > 0.5 && _hash(id, 2) < 0.6) blot(moldCore, size * 0.45);
          }
        }
        if (rot <= 0.5 &&
            d > 0.75 &&
            s.noise[id] > 0.55 &&
            (id * 7919) % 5 == 0) {
          final rm = (r0 + r1) / 2, am = (a + b) / 2;
          final xm = cx + rm * math.sin(am),
              ym = (y0 + y1) / 2 + rm * t * math.cos(am);
          final dx = 2.6 * math.cos(am);
          hatches
            ..moveTo(xm - dx, ym + 1)
            ..lineTo(xm + dx, ym - 1);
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

    // Fleischschichten
    final layer = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = rot > 0.5 ? const Color(0x8C373C1E) : const Color(0x994B3022);
    c.drawPath(hatches, layer);
    if (moldDensity > 0) {
      c.drawPath(
        moldHalo,
        Paint()
          ..color = Color.lerp(
            const Color(0xFF96AA69),
            const Color(0xFFC8D6AA),
            rot,
          )!.withValues(alpha: 0.55 + 0.35 * rot),
      );
      if (rot > 0.5) {
        c.drawPath(moldCore, Paint()..color = const Color(0xE6566834));
      }
    }
    for (var k = 3; k < meatRows; k += 4) {
      final y1 = g.rowY(k + 1, rows), r1 = g.radiusAt(y1) * scale;
      c.drawArc(
        Rect.fromCenter(
          center: Offset(cx, y1),
          width: r1 * 2,
          height: r1 * t * 2,
        ),
        (k ~/ 4).isOdd ? 0.12 : 0.45,
        math.pi * 0.75,
        false,
        layer,
      );
    }

    // Oberseite und obere Platte
    final rTop = g.rt * scale;
    if (rTop > 0) {
      final rBot = g.rb * scale;
      final foot = Rect.fromLTRB(
        cx - rBot,
        g.bot - rBot * t,
        cx + rBot,
        g.bot + rBot * t,
      );
      final contour = Path()
        ..moveTo(cx + rTop, g.top)
        ..lineTo(cx + rBot, g.bot)
        ..arcTo(foot, 0, math.pi, false)
        ..lineTo(cx - rTop, g.top);
      layer
        ..color = _ink
        ..strokeWidth = 2.6;
      c.drawPath(contour, layer);
      _ellipse(
        c,
        cx,
        g.top,
        rTop,
        rTop * t,
        p
          ..color = rot > 0
              ? Color(meatArgb(1, 0, 0.55, rot, 0.5))
              : const Color(0xFF7A4A26),
      );
      _ellipse(c, cx, g.top, rTop, rTop * t, layer);
    }
    _ellipse(
      c,
      cx,
      g.top - 3,
      g.rt * 0.55,
      g.rt * 0.55 * t,
      p..color = const Color(0xFFC5BAA2),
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
      final slash = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = _ink;
      c.drawPath(path, slash);
      c.drawPath(
        path,
        slash
          ..strokeWidth = 2
          ..color = _cream,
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

  /// Gammelspieß: Fliegen um den Spieß, Gestank und Pfütze.
  void _drawGammel(Canvas c, ShopLayout g) {
    final rot = state.shownRot;
    final time = reduceMotion ? 0.0 : state.time;
    final cx = g.cx;
    // Pfütze auf der unteren Platte.
    if (rot >= 0.85) {
      final y = g.bot + g.rb * g.t;
      _ellipse(
        c,
        cx,
        y,
        g.rb * 0.75,
        g.rb * 0.75 * g.t * 0.6,
        Paint()..color = const Color(0xD96F7A3E),
      );
      _ellipse(
        c,
        cx - g.rb * 0.15,
        y - 1,
        g.rb * 0.3,
        g.rb * 0.3 * g.t * 0.3,
        Paint()..color = const Color(0x99BED278),
      );
    }
    // Gestank: drei Wellenlinien über dem Deckel.
    if (rot >= 0.6) {
      final a = ((rot - 0.6) / 0.3).clamp(0.0, 1.0);
      final stink = Path();
      for (var i = 0; i < 3; i++) {
        final x0 = cx + (i - 1) * g.rt * 0.45;
        final y0 = g.top - g.rt * 0.5;
        for (var sgm = 0; sgm <= 10; sgm++) {
          final x = x0 + math.sin(time * 2 + 2.1 * i + sgm * 0.9) * 5;
          final y = y0 - sgm * 6;
          sgm == 0 ? stink.moveTo(x, y) : stink.lineTo(x, y);
        }
      }
      c.drawPath(
        stink,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Color.fromRGBO(156, 196, 106, 0.35 + 0.4 * a),
      );
    }
    // Fliegen kreisen um den Spieß.
    final flies = rot >= 0.85
        ? 5
        : rot >= 0.55
        ? 3
        : rot >= 0.25
        ? 1
        : 0;
    if (flies == 0) return;
    final bodies = Path(), wings = Path();
    final height = g.bot - g.top;
    for (var i = 0; i < flies; i++) {
      final ph = i * 2.4 + time;
      final x =
          cx +
          math.sin(ph * 1.3) * (g.rt + 16 + 6 * i) +
          math.sin(ph * 5.1) * 6;
      final y =
          g.top +
          height * (0.1 + 0.17 * i) +
          math.sin(ph * 0.9) * 40 +
          math.cos(ph * 4.3) * 7;
      final flap = reduceMotion ? 1.0 : 1 + 0.35 * math.sin(ph * 40);
      bodies.addOval(
        Rect.fromCenter(center: Offset(x, y), width: 6, height: 4.4),
      );
      for (final side in [-1.0, 1.0]) {
        final wing = Path()
          ..addOval(
            Rect.fromCenter(center: Offset.zero, width: 6.8, height: 4 * flap),
          );
        final m = Matrix4.identity()
          ..translateByDouble(x + side * 2.4, y - 2.2, 0, 1)
          ..rotateZ(side * 0.5);
        wings.addPath(wing, Offset.zero, matrix4: m.storage);
      }
    }
    c.drawPath(wings, Paint()..color = const Color(0xB3DCE6F0));
    c.drawPath(bodies, Paint()..color = const Color(0xFF1A1A1A));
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

/// Fester Zufallswert 0..1 je Segment [id] und Kanal [s].
double _hash(int id, int s) {
  final v = math.sin(id * 12.9898 + s * 78.233) * 43758.5453;
  return v - v.floorToDouble();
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
