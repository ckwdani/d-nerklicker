import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../strings/farm.dart';
import 'farm/herd_view.dart';
import 'game_state.dart';

/// Die Wiese mit den Farms. Jede Farm lässt einen Dönerspieß wachsen,
/// fertige Spieße sammelt man durch Antippen ein.
class FarmMeadow extends StatelessWidget {
  const FarmMeadow({
    super.key,
    required this.game,
    required this.frame,
    required this.onCollect,
    this.insets = EdgeInsets.zero,
  });

  final GameState game;
  final ValueListenable<int> frame;
  final void Function(int farm) onCollect;

  /// Platz für HUD, Upgrade-Leiste und Knöpfe, den die Farms freilassen.
  final EdgeInsets insets;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: _MeadowPainter())),
        // Die Tiere laufen auf der Wiese unterhalb des Horizonts herum.
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, box) {
              final top = math.max(box.maxHeight * 0.3, insets.top * 0.6);
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  insets.left + 4,
                  top,
                  insets.right + 4,
                  math.max(8, insets.bottom * 0.5),
                ),
                child: HerdView(herd: game.herd, frame: frame),
              );
            },
          ),
        ),
        Positioned.fill(
          child: Padding(
            padding: insets,
            child: Center(
              child: SingleChildScrollView(
                child: ValueListenableBuilder<int>(
                  valueListenable: frame,
                  builder: (context, _, _) => Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 10,
                    children: [
                      for (var i = 0; i < game.farms.length; i++) _farm(i),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _farm(int i) {
    final ready = game.farmReady(i);
    final progress = game.farmProgress(i);
    final left = ready > 0
        ? null
        : (game.config.farmInterval * (1 - progress)).ceil();
    return Semantics(
      button: true,
      label: FarmText.status(i + 1, ready),
      child: GestureDetector(
        key: ValueKey('farm-$i'),
        behavior: HitTestBehavior.opaque,
        onTap: () => onCollect(i),
        child: SizedBox(
          width: 100,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 100,
                height: 86,
                child: CustomPaint(
                  painter: _FarmPainter(
                    progress: ready > 0 ? 1 : progress,
                    ready: ready > 0,
                    time: game.time,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: ready > 0
                      ? const Color(0xFFFFD34D)
                      : const Color(0xE61B1512),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ready > 0 ? FarmText.collect : FarmText.countdown(left!),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: ready > 0
                        ? const Color(0xFF1B1512)
                        : const Color(0xFFF3E6D6),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kleiner deterministischer Zufall, damit die Wiese immer gleich aussieht.
class _Rng {
  _Rng(this.seed);
  int seed;
  double next() {
    seed = (seed * 16807) % 2147483647;
    return seed / 2147483647;
  }
}

class _MeadowPainter extends CustomPainter {
  const _MeadowPainter();

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final r = _Rng(11);
    final horizon = h * 0.26;

    // Himmel mit Sonne und Wolken
    final sky = Rect.fromLTWH(0, 0, w, horizon);
    c.drawRect(
      sky,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6FB6EA), Color(0xFFD6EEF8)],
        ).createShader(sky),
    );
    final sun = Offset(w * 0.78, horizon * 0.42);
    c.drawCircle(
      sun,
      horizon * 0.5,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x88FFF3B0), Color(0x00FFF3B0)],
        ).createShader(Rect.fromCircle(center: sun, radius: horizon * 0.5)),
    );
    c.drawCircle(sun, horizon * 0.13, Paint()..color = const Color(0xFFFFE98A));
    for (final (cx, cy, k) in [
      (0.18, 0.35, 1.0),
      (0.52, 0.22, 0.8),
      (0.9, 0.7, 0.6),
    ]) {
      _cloud(c, Offset(w * cx, horizon * cy), horizon * 0.12 * k);
    }

    // Hügel: hinten bläulich, vorn grüner, mit ein paar Bäumen
    _hill(
      c,
      w,
      horizon - h * 0.05,
      h * 0.035,
      2.2,
      0.4,
      const Color(0xFF8DB98A),
      h,
    );
    final mid = _hill(
      c,
      w,
      horizon - h * 0.015,
      h * 0.03,
      3.1,
      1.3,
      const Color(0xFF6CA350),
      h,
    );
    for (var i = 0; i < 7; i++) {
      final x = r.next() * w;
      final y = mid(x) + 2;
      final t = 6 + r.next() * 6;
      c.drawRect(
        Rect.fromLTWH(x - 1.2, y - t * 0.6, 2.4, t * 0.6),
        Paint()..color = const Color(0xFF5B3A22),
      );
      c.drawCircle(
        Offset(x, y - t * 0.9),
        t * 0.55,
        Paint()..color = const Color(0xFF3F7A2E),
      );
      c.drawCircle(
        Offset(x - t * 0.15, y - t * 1.05),
        t * 0.3,
        Paint()..color = const Color(0xFF58953F),
      );
    }

    // Wiese
    final meadow = Rect.fromLTWH(0, horizon, w, h - horizon);
    c.drawRect(
      meadow,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF86BE55), Color(0xFF5E9A36), Color(0xFF4C842B)],
        ).createShader(meadow),
    );
    // Gemähte Streifen
    final stripe = Paint()..color = const Color(0x0FFFFFFF);
    for (var k = 0; k < 8; k += 2) {
      final y0 = horizon + (h - horizon) * k / 8;
      c.drawRect(Rect.fromLTWH(0, y0, w, (h - horizon) / 8), stripe);
    }

    // Feldweg, der sich zum Horizont schlängelt
    final path = Path();
    const steps = 24;
    final left = <Offset>[], right = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final y = horizon + (h - horizon) * t;
      final x = w * (0.5 + 0.22 * math.sin(t * math.pi * 1.6 + 0.6));
      final half = 3 + t * t * w * 0.09;
      left.add(Offset(x - half, y));
      right.add(Offset(x + half, y));
    }
    path.moveTo(left.first.dx, left.first.dy);
    for (final o in left.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    for (final o in right.reversed) {
      path.lineTo(o.dx, o.dy);
    }
    path.close();
    c.drawPath(path, Paint()..color = const Color(0xFFC9A877));
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF9C7E52),
    );
    final pebble = Paint()..color = const Color(0x339C7E52);
    for (var i = 0; i < 40; i++) {
      final t = r.next();
      final k = (t * steps).floor().clamp(0, steps - 1);
      final a = Offset.lerp(left[k], right[k], r.next())!;
      c.drawCircle(a, 1 + t * 1.5, pebble);
    }

    // Zaun am Horizont
    final wood = Paint()
      ..color = const Color(0xFF8A5E36)
      ..strokeWidth = 2.5;
    final fy = horizon + 4;
    c.drawLine(Offset(0, fy + 3), Offset(w, fy + 3), wood);
    c.drawLine(Offset(0, fy + 9), Offset(w, fy + 9), wood);
    for (var x = 6.0; x < w; x += 26) {
      c.drawRect(
        Rect.fromLTWH(x, fy - 2, 3.5, 16),
        Paint()..color = const Color(0xFF6F4A2A),
      );
    }

    // Grasbüschel in verschiedenen Grüntönen
    const greens = [Color(0xFF3F7424), Color(0xFF4E8A2E), Color(0xFF6DA845)];
    final blade = Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 220; i++) {
      final y = horizon + 20 + r.next() * (h - horizon - 20);
      final x = r.next() * w;
      final k = 0.6 + (y - horizon) / (h - horizon) * 0.8;
      blade.color = greens[(r.next() * 3).floor()];
      for (final dx in [-3.0, 0.0, 3.0]) {
        c.drawLine(
          Offset(x, y),
          Offset(x + dx * k, y - (6 + r.next() * 4) * k),
          blade,
        );
      }
    }

    // Blumen
    const petals = [Color(0xFFFFFFFF), Color(0xFFFFE27A), Color(0xFFF7A8C8)];
    for (var i = 0; i < 46; i++) {
      final y = horizon + 24 + r.next() * (h - horizon - 24);
      final x = r.next() * w;
      final k = 0.7 + (y - horizon) / (h - horizon) * 0.7;
      final col = petals[(r.next() * 3).floor()];
      final pp = Paint()..color = col;
      for (var a = 0; a < 5; a++) {
        final ang = a * math.pi * 2 / 5;
        c.drawCircle(
          Offset(x + math.cos(ang) * 2.2 * k, y + math.sin(ang) * 2.2 * k),
          1.6 * k,
          pp,
        );
      }
      c.drawCircle(
        Offset(x, y),
        1.2 * k,
        Paint()..color = const Color(0xFFE8A020),
      );
    }
  }

  void _cloud(Canvas c, Offset o, double s) {
    final p = Paint()..color = const Color(0xE6FFFFFF);
    c.drawCircle(o, s, p);
    c.drawCircle(o + Offset(s * 0.9, s * 0.2), s * 0.8, p);
    c.drawCircle(o + Offset(-s * 0.9, s * 0.25), s * 0.7, p);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(o.dx - s * 1.5, o.dy, o.dx + s * 1.6, o.dy + s * 0.9),
        Radius.circular(s * 0.45),
      ),
      p,
    );
  }

  /// Zeichnet einen Hügelzug und gibt seine Höhe je x zurück.
  double Function(double) _hill(
    Canvas c,
    double w,
    double base,
    double amp,
    double waves,
    double phase,
    Color color,
    double h,
  ) {
    double y(double x) =>
        base - math.sin(x / w * math.pi * waves + phase) * amp;
    final path = Path()..moveTo(0, y(0));
    for (var x = 0.0; x <= w; x += 6) {
      path.lineTo(x, y(x));
    }
    path
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    c.drawPath(path, Paint()..color = color);
    return y;
  }

  @override
  bool shouldRepaint(_MeadowPainter old) => false;
}

/// Eine Farm: Scheune mit Heuballen und ein eingezäunter Acker, auf dem ein
/// Dönerspieß wächst.
class _FarmPainter extends CustomPainter {
  _FarmPainter({
    required this.progress,
    required this.ready,
    required this.time,
  });

  final double progress;
  final bool ready;
  final double time;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;

    // Schatten unter dem Acker
    c.drawOval(
      Rect.fromLTWH(2, h * 0.78, w - 4, h * 0.2),
      Paint()..color = const Color(0x33000000),
    );

    // Acker, leicht perspektivisch
    final top = h * 0.46, bottom = h * 0.9;
    final field = Path()
      ..moveTo(w * 0.1, top)
      ..lineTo(w * 0.9, top)
      ..lineTo(w * 0.97, bottom)
      ..lineTo(w * 0.03, bottom)
      ..close();
    c.drawPath(
      field,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8A5C34), Color(0xFF6B4426)],
        ).createShader(Rect.fromLTRB(0, top, w, bottom)),
    );
    // Furchen mit hellem Kamm und kleinen Keimlingen
    final ridge = Paint()
      ..color = const Color(0xFF9E6D40)
      ..strokeWidth = 2;
    final furrow = Paint()
      ..color = const Color(0xFF4F311A)
      ..strokeWidth = 1.5;
    final sprout = Paint()
      ..color = const Color(0xFF7CC04A)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var k = 1; k <= 4; k++) {
      final t = k / 5;
      final y = top + (bottom - top) * t;
      final inset = w * (0.1 - 0.07 * t) + 4;
      c.drawLine(Offset(inset, y - 1.5), Offset(w - inset, y - 1.5), ridge);
      c.drawLine(Offset(inset, y + 1), Offset(w - inset, y + 1), furrow);
      for (var x = inset + 5; x < w * 0.5; x += 9) {
        c.drawLine(Offset(x, y - 2), Offset(x - 2, y - 5), sprout);
        c.drawLine(Offset(x, y - 2), Offset(x + 2, y - 5), sprout);
      }
    }
    // Zaun vorn
    final rail = Paint()
      ..color = const Color(0xFFB98A55)
      ..strokeWidth = 2;
    c.drawLine(
      Offset(w * 0.03, bottom - 3),
      Offset(w * 0.97, bottom - 3),
      rail,
    );
    for (var x = w * 0.05; x < w * 0.97; x += w * 0.15) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 1.5, bottom - 9, 3, 10),
          const Radius.circular(1),
        ),
        Paint()..color = const Color(0xFF8A5E36),
      );
    }

    _barn(c, w * 0.05, h * 0.08, w * 0.36, h * 0.44);
    _hayBale(c, Offset(w * 0.46, h * 0.47), w * 0.07);
    _spit(c, Offset(w * 0.7, h * 0.74), h);
  }

  void _barn(Canvas c, double x, double y, double bw, double bh) {
    final wallTop = y + bh * 0.38;
    final wall = Rect.fromLTWH(x, wallTop, bw, y + bh - wallTop);
    c.drawRect(wall, Paint()..color = const Color(0xFFB8402E));
    // Bretter
    final plank = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 1;
    for (var px = x + bw / 6; px < x + bw; px += bw / 6) {
      c.drawLine(Offset(px, wallTop), Offset(px, wall.bottom), plank);
    }
    // Dach mit Schatten
    final roof = Path()
      ..moveTo(x - 3, wallTop + 1)
      ..lineTo(x + bw / 2, y)
      ..lineTo(x + bw + 3, wallTop + 1)
      ..close();
    c.drawPath(roof, Paint()..color = const Color(0xFF6B2E22));
    c.drawPath(
      Path()
        ..moveTo(x + bw / 2, y)
        ..lineTo(x + bw + 3, wallTop + 1)
        ..lineTo(x + bw / 2, wallTop + 1)
        ..close(),
      Paint()..color = const Color(0x33000000),
    );
    c.drawPath(
      roof,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFFF3E6D6),
    );
    // Heuboden-Fenster
    final win = Rect.fromCenter(
      center: Offset(x + bw / 2, wallTop - bh * 0.1),
      width: bw * 0.2,
      height: bh * 0.13,
    );
    c.drawRect(win, Paint()..color = const Color(0xFF3A2016));
    // Tor mit weißem X
    final door = Rect.fromLTWH(
      x + bw * 0.28,
      wall.top + wall.height * 0.3,
      bw * 0.44,
      wall.height * 0.7,
    );
    c.drawRect(door, Paint()..color = const Color(0xFF8E2F22));
    final trim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFFF3E6D6);
    c.drawRect(door, trim);
    c.drawLine(door.topLeft, door.bottomRight, trim);
    c.drawLine(door.topRight, door.bottomLeft, trim);
    c.drawRect(wall, trim..strokeWidth = 1.2);
  }

  void _hayBale(Canvas c, Offset o, double r) {
    c.drawOval(
      Rect.fromCenter(
        center: o + Offset(0, r * 0.9),
        width: r * 2.4,
        height: r * 0.6,
      ),
      Paint()..color = const Color(0x33000000),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: o, width: r * 2.2, height: r * 1.7),
        Radius.circular(r * 0.4),
      ),
      Paint()..color = const Color(0xFFE2B84E),
    );
    final band = Paint()
      ..color = const Color(0xFFB88A2A)
      ..strokeWidth = 1.2;
    c.drawLine(
      o + Offset(-r * 0.4, -r * 0.85),
      o + Offset(-r * 0.4, r * 0.85),
      band,
    );
    c.drawLine(
      o + Offset(r * 0.4, -r * 0.85),
      o + Offset(r * 0.4, r * 0.85),
      band,
    );
  }

  /// Der Spieß steckt im Acker und wächst mit [progress].
  void _spit(Canvas c, Offset base, double h) {
    final grow = Curves.easeOut.transform(progress.clamp(0.0, 1.0));
    final bounce = ready ? math.sin(time * 6).abs() * 3 : 0.0;
    final hgt = 10 + grow * h * 0.56;
    final b = base.translate(0, -bounce);
    final topY = b.dy - hgt;
    final rt = 5 + grow * 11, rb = 3 + grow * 6;
    final cx = b.dx;

    if (ready) {
      final glowC = Offset(cx, topY + hgt * 0.5);
      c.drawCircle(
        glowC,
        hgt * 0.7,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xAAFFD34D), Color(0x00FFD34D)],
          ).createShader(Rect.fromCircle(center: glowC, radius: hgt * 0.7)),
      );
    }
    // Erdhügel
    c.drawOval(
      Rect.fromCenter(
        center: base + const Offset(0, 1),
        width: rb * 3.4,
        height: 6,
      ),
      Paint()..color = const Color(0xFF5A3A1E),
    );
    // Stange
    c.drawLine(
      Offset(cx, topY - 6),
      Offset(cx, b.dy + 2),
      Paint()
        ..color = const Color(0xFFC4CACF)
        ..strokeWidth = 2,
    );
    // Fleisch mit runder Schattierung
    final meat = Path()
      ..moveTo(cx - rt, topY)
      ..lineTo(cx + rt, topY)
      ..lineTo(cx + rb, b.dy)
      ..lineTo(cx - rb, b.dy)
      ..close();
    final light = Color.lerp(
      const Color(0xFFF0B49C),
      const Color(0xFFC07A40),
      grow,
    )!;
    final dark = Color.lerp(
      const Color(0xFFC07862),
      const Color(0xFF7A4220),
      grow,
    )!;
    c.drawPath(
      meat,
      Paint()
        ..shader = LinearGradient(
          colors: [dark, light, light, dark],
          stops: const [0, 0.35, 0.55, 1],
        ).createShader(Rect.fromLTRB(cx - rt, topY, cx + rt, b.dy)),
    );
    final ring = Paint()
      ..color = const Color(0x553A1E0C)
      ..strokeWidth = 1;
    for (var k = 1; k < 6; k++) {
      final t = k / 6;
      final y = topY + (b.dy - topY) * t;
      final r = rt + (rb - rt) * t;
      c.drawArc(
        Rect.fromCenter(center: Offset(cx, y), width: r * 2, height: 3),
        0,
        math.pi,
        false,
        ring..style = PaintingStyle.stroke,
      );
    }
    // Deckel oben
    c.drawOval(
      Rect.fromCenter(
        center: Offset(cx, topY),
        width: rt * 2,
        height: 4 + grow * 2,
      ),
      Paint()..color = dark,
    );
    // Kleine Blätter am Fuß, solange er noch jung ist
    if (grow < 0.6) {
      final leaf = Paint()..color = const Color(0xFF6DB33F);
      c.drawOval(
        Rect.fromCenter(center: b + Offset(-rb - 3, -2), width: 7, height: 3.5),
        leaf,
      );
      c.drawOval(
        Rect.fromCenter(center: b + Offset(rb + 3, -3), width: 7, height: 3.5),
        leaf,
      );
    }
    // Funkeln, wenn er fertig ist
    if (ready) {
      final star = Paint()..color = const Color(0xFFFFF4C2);
      for (var k = 0; k < 3; k++) {
        final a = time * 2 + k * 2.1;
        final o = Offset(
          cx + math.cos(a) * (rt + 6),
          topY + hgt * (0.2 + 0.3 * k) + math.sin(a) * 3,
        );
        final sz = 1.5 + (math.sin(time * 5 + k) + 1);
        c.drawPath(
          Path()
            ..moveTo(o.dx, o.dy - sz * 2)
            ..lineTo(o.dx + sz * 0.5, o.dy)
            ..lineTo(o.dx, o.dy + sz * 2)
            ..lineTo(o.dx - sz * 0.5, o.dy)
            ..close(),
          star,
        );
        c.drawPath(
          Path()
            ..moveTo(o.dx - sz * 2, o.dy)
            ..lineTo(o.dx, o.dy + sz * 0.5)
            ..lineTo(o.dx + sz * 2, o.dy)
            ..lineTo(o.dx, o.dy - sz * 0.5)
            ..close(),
          star,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FarmPainter old) =>
      old.progress != progress || old.ready != ready || old.time != time;
}
