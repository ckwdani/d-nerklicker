import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../strings/farm.dart';
import 'game_state.dart';

/// Die Wiese mit der einen Farm. Ihre Behausungen wachsen mit jeder
/// Ausbaustufe, die Tiere laufen im Gehege herum, fertige Spieße sammelt
/// man durch Antippen ein. Je produktiver die Farm, desto industrieller
/// sieht alles aus ([GameConfig.farmIndustryStage]).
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
  final VoidCallback onCollect;

  /// Platz für HUD, Upgrade-Leiste und Knöpfe, den die Farm freilässt.
  final EdgeInsets insets;

  /// Höchste Optikstufe, die gezeichnet wird.
  static int get maxStage => FarmText.industryStageNames.length - 1;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: frame,
      builder: (context, _, _) {
        final c = game.config;
        final stage = c.farmIndustryStage.clamp(0, maxStage);
        final ready = game.farmReady;
        final progress = game.farmProgress;
        final interval = game.farmSpitInterval;
        final left = ready > 0 || interval.isInfinite
            ? null
            : (interval * (1 - progress)).ceil();
        return Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  key: ValueKey('farm-meadow-$stage'),
                  painter: _MeadowPainter(stage: stage),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: insets,
                child: Semantics(
                  button: true,
                  label: FarmText.status(
                    ready,
                    game.farmAnimals,
                    c.farmAnimalCapacity,
                  ),
                  child: GestureDetector(
                    key: const ValueKey('farm-collect'),
                    behavior: HitTestBehavior.opaque,
                    onTap: onCollect,
                    child: Column(
                      children: [
                        Expanded(
                          child: CustomPaint(
                            key: const ValueKey('farm-scene'),
                            size: Size.infinite,
                            painter: FarmScenePainter(
                              stage: stage,
                              housings: c.housingCount,
                              animals: game.farmAnimals,
                              progress: ready > 0 ? 1 : progress,
                              ready: ready > 0,
                              time: game.time,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _chip(
                              FarmText.stageName(stage),
                              const Color(0xE61B1512),
                              const Color(0xFFB8F08F),
                            ),
                            _chip(
                              FarmText.animals(
                                game.farmAnimals,
                                c.farmAnimalCapacity,
                              ),
                              const Color(0xE61B1512),
                              const Color(0xFFF3E6D6),
                            ),
                            _chip(
                              ready > 0
                                  ? '${FarmText.collect} ×$ready'
                                  : left == null
                                  ? FarmText.countdown(0)
                                  : FarmText.countdown(left),
                              ready > 0
                                  ? const Color(0xFFFFD34D)
                                  : const Color(0xE61B1512),
                              ready > 0
                                  ? const Color(0xFF1B1512)
                                  : const Color(0xFFF3E6D6),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _chip(String text, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: fg,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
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

/// Hintergrund: Himmel, Hügel und Wiese. Ab Stufe 2 wird die Wiese
/// zugepflastert, ab Stufe 3 grau, in der Fleischfabrik hängt Smog am Himmel.
class _MeadowPainter extends CustomPainter {
  const _MeadowPainter({required this.stage});

  final int stage;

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

    // Blumen: je industrieller, desto weniger
    const petals = [Color(0xFFFFFFFF), Color(0xFFFFE27A), Color(0xFFF7A8C8)];
    final flowers = (46 * (1 - stage / 4)).round().clamp(0, 46);
    for (var i = 0; i < flowers; i++) {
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
    _industrialOverlay(c, w, h, horizon);
  }

  void _industrialOverlay(Canvas c, double w, double h, double horizon) {
    if (stage >= 3) {
      // Graue Schleier über Wiese und Hügeln
      c.drawRect(
        Rect.fromLTWH(0, horizon - h * 0.08, w, h),
        Paint()..color = Color.fromARGB(stage >= 4 ? 120 : 70, 120, 122, 112),
      );
    }
    if (stage >= 2) {
      // Betonplatten mit Fugen auf dem Hof
      final top = horizon + (h - horizon) * (stage >= 4 ? 0.05 : 0.35);
      final yard = Rect.fromLTWH(0, top, w, h - top);
      c.drawRect(
        yard,
        Paint()..color = Color.fromARGB(stage >= 3 ? 235 : 160, 150, 148, 140),
      );
      final joint = Paint()
        ..color = const Color(0x40000000)
        ..strokeWidth = 1;
      for (var y = top; y < h; y += 34) {
        c.drawLine(Offset(0, y), Offset(w, y), joint);
      }
      for (var x = 0.0; x < w; x += 46) {
        c.drawLine(Offset(x, top), Offset(x, h), joint);
      }
    }
    if (stage >= 4) {
      // Smog
      final sky = Rect.fromLTWH(0, 0, w, horizon);
      c.drawRect(
        sky,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x99606058), Color(0x55A09A80)],
          ).createShader(sky),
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
  bool shouldRepaint(_MeadowPainter old) => old.stage != stage;
}

/// Die eine Farm: oben die Behausungen (eine je Ausbaustufe), unten das
/// Gehege mit den Tieren und rechts der Spieß, der gerade entsteht.
///
/// Optikstufen ([stage], siehe `FarmText.industryStageNames`):
/// 0 rote Holzscheunen, 1 Scheunen mit Silos, 2 Großställe mit Blechdach,
/// 3 graue Mastställe mit Lüftern, 4 Betonhallen mit Schornsteinen.
class FarmScenePainter extends CustomPainter {
  FarmScenePainter({
    required this.stage,
    required this.housings,
    required this.animals,
    required this.progress,
    required this.ready,
    required this.time,
  });

  final int stage;
  final int housings;
  final int animals;
  final double progress;
  final bool ready;
  final double time;

  /// Breiteste Behausung in Pixeln.
  static const double maxHousingWidth = 150;

  /// Spalten für [n] Behausungen.
  static int columnsFor(int n) => n <= 3
      ? math.max(1, n)
      : n <= 8
      ? 4
      : 6;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    if (w <= 0 || h <= 0) return;

    // ---- Behausungen ----
    final n = math.max(1, housings);
    final cols = columnsFor(n);
    final rows = (n / cols).ceil();
    final areaH = h * 0.5;
    // Behausungen nie riesig, auch wenn es erst eine gibt.
    final cellW = math.min(w / cols, maxHousingWidth);
    final left = (w - cellW * cols) / 2;
    final cellH = math.min(areaH / rows, cellW * 0.9);
    final top = areaH - cellH * rows;
    for (var i = 0; i < n; i++) {
      final row = i ~/ cols, col = i % cols;
      // Letzte Reihe mittig, wenn sie nicht voll ist
      final inRow = row == rows - 1 ? n - row * cols : cols;
      final offset = (cols - inRow) * cellW / 2;
      final x = left + offset + col * cellW + cellW * 0.06;
      final y = top + row * cellH + cellH * 0.04;
      _housing(c, x, y, cellW * 0.88, cellH * 0.92, i);
    }

    // ---- Gehege ----
    final pen = Rect.fromLTWH(w * 0.02, h * 0.55, w * 0.7, h * 0.43);
    _pen(c, pen);
    paintFarmAnimals(c, pen.deflate(8), animals, time, stage);

    // ---- Spieß ----
    _spit(c, Offset(w * 0.86, h * 0.94), h * 0.55);
  }

  void _housing(Canvas c, double x, double y, double bw, double bh, int i) {
    switch (stage) {
      case 0:
        _barn(c, x, y, bw * 0.8, bh);
        _hayBale(c, Offset(x + bw * 0.9, y + bh * 0.9), bw * 0.07);
      case 1:
        _barn(c, x, y, bw * 0.78, bh);
        _silo(c, x + bw * 0.82, y + bh * 0.12, bw * 0.16, bh * 0.88, false);
      case 2:
        _shed(c, x, y, bw * 0.8, bh);
        _silo(c, x + bw * 0.83, y + bh * 0.05, bw * 0.16, bh * 0.95, true);
      case 3:
        _hall(c, x, y, bw, bh, i);
      default:
        _factory(c, x, y, bw, bh, i);
    }
  }

  /// Blechdach-Großstall (Stufe 2).
  void _shed(Canvas c, double x, double y, double bw, double bh) {
    final wallTop = y + bh * 0.35;
    final wall = Rect.fromLTWH(x, wallTop, bw, y + bh - wallTop);
    c.drawRect(wall, Paint()..color = const Color(0xFFA84A32));
    final roof = Path()
      ..moveTo(x - 4, wallTop + 2)
      ..lineTo(x + bw * 0.2, y + bh * 0.08)
      ..lineTo(x + bw * 0.8, y + bh * 0.08)
      ..lineTo(x + bw + 4, wallTop + 2)
      ..close();
    c.drawPath(roof, Paint()..color = const Color(0xFF9AA3A8));
    final rib = Paint()
      ..color = const Color(0x55000000)
      ..strokeWidth = 1;
    for (var k = 1; k < 8; k++) {
      final rx = x + bw * k / 8;
      c.drawLine(Offset(rx, y + bh * 0.1), Offset(rx, wallTop), rib);
    }
    // Große Schiebetür und Fensterband
    final door = Rect.fromLTWH(
      x + bw * 0.32,
      wall.top + wall.height * 0.25,
      bw * 0.36,
      wall.height * 0.75,
    );
    c.drawRect(door, Paint()..color = const Color(0xFF6E5A4C));
    final win = Paint()..color = const Color(0xFFCFE6F0);
    for (final fx in [0.08, 0.76]) {
      c.drawRect(
        Rect.fromLTWH(x + bw * fx, wall.top + 4, bw * 0.16, wall.height * 0.2),
        win,
      );
    }
    c.drawRect(
      wall,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x66000000),
    );
  }

  /// Grauer Maststall mit Lüftern auf dem Dach (Stufe 3).
  void _hall(Canvas c, double x, double y, double bw, double bh, int i) {
    final wallTop = y + bh * 0.3;
    final wall = Rect.fromLTWH(x, wallTop, bw, y + bh - wallTop);
    c.drawRect(wall, Paint()..color = const Color(0xFFB9BDB8));
    // flaches Dach
    c.drawRect(
      Rect.fromLTWH(x - 2, wallTop - bh * 0.08, bw + 4, bh * 0.08),
      Paint()..color = const Color(0xFF6F7577),
    );
    // Lüfter drehen sich
    final fans = math.max(1, (bw / 26).floor());
    for (var k = 0; k < fans; k++) {
      final fc = Offset(x + bw * (k + 0.5) / fans, wallTop - bh * 0.16);
      final r = math.min(bh * 0.09, bw / fans * 0.3);
      c.drawCircle(fc, r, Paint()..color = const Color(0xFF4E5456));
      final blade = Paint()
        ..color = const Color(0xFFD0D4D2)
        ..strokeWidth = 1.4;
      final a = time * 4 + i + k;
      for (var q = 0; q < 2; q++) {
        final ang = a + q * math.pi / 2;
        c.drawLine(
          fc + Offset(math.cos(ang), math.sin(ang)) * r * 0.85,
          fc - Offset(math.cos(ang), math.sin(ang)) * r * 0.85,
          blade,
        );
      }
    }
    // Fensterschlitze und Rolltor
    final slit = Paint()..color = const Color(0xFF3B4244);
    for (var k = 0; k < 6; k++) {
      c.drawRect(
        Rect.fromLTWH(x + bw * (0.05 + k * 0.155), wall.top + 5, bw * 0.1, 3),
        slit,
      );
    }
    final door = Rect.fromLTWH(
      x + bw * 0.35,
      wall.top + wall.height * 0.35,
      bw * 0.3,
      wall.height * 0.65,
    );
    c.drawRect(door, Paint()..color = const Color(0xFF7D8486));
    final line = Paint()
      ..color = const Color(0x44000000)
      ..strokeWidth = 1;
    for (var yy = door.top + 3; yy < door.bottom; yy += 3) {
      c.drawLine(Offset(door.left, yy), Offset(door.right, yy), line);
    }
  }

  /// Betonhalle mit Schornstein, Rauch und Rohren (Stufe 4).
  void _factory(Canvas c, double x, double y, double bw, double bh, int i) {
    final wallTop = y + bh * 0.4;
    final wall = Rect.fromLTWH(x, wallTop, bw, y + bh - wallTop);
    // Sägezahndach
    final roof = Path()..moveTo(x, wallTop);
    const teeth = 3;
    for (var k = 0; k < teeth; k++) {
      final x0 = x + bw * k / teeth, x1 = x + bw * (k + 1) / teeth;
      roof
        ..lineTo(x0, wallTop - bh * 0.14)
        ..lineTo(x1, wallTop);
    }
    roof.close();
    c.drawPath(roof, Paint()..color = const Color(0xFF5E6364));
    c.drawRect(wall, Paint()..color = const Color(0xFF8E9290));
    // Schornstein mit Rauch
    final chimney = Rect.fromLTWH(
      x + bw * 0.78,
      y + bh * 0.02,
      bw * 0.1,
      wallTop - y - bh * 0.02,
    );
    c.drawRect(chimney, Paint()..color = const Color(0xFF6B4A3A));
    c.drawRect(
      Rect.fromLTWH(chimney.left, chimney.top + 4, chimney.width, 3),
      Paint()..color = const Color(0xFFE8E2D0),
    );
    for (var k = 0; k < 3; k++) {
      final t = (time * 0.4 + k / 3 + i * 0.13) % 1;
      final o = Offset(
        chimney.center.dx + t * bw * 0.12,
        chimney.top - t * bh * 0.3,
      );
      c.drawCircle(
        o,
        bw * (0.04 + t * 0.06),
        Paint()..color = Color.fromARGB((120 * (1 - t)).round(), 90, 90, 90),
      );
    }
    // Rohr zur Nachbarhalle
    c.drawRect(
      Rect.fromLTWH(x + bw * 0.9, wall.top + wall.height * 0.3, bw * 0.16, 4),
      Paint()..color = const Color(0xFFB0B6B8),
    );
    // Warnstreifen am Tor
    final door = Rect.fromLTWH(
      x + bw * 0.3,
      wall.top + wall.height * 0.3,
      bw * 0.4,
      wall.height * 0.7,
    );
    c.drawRect(door, Paint()..color = const Color(0xFF3F4445));
    c.save();
    c.clipRect(Rect.fromLTWH(door.left, door.top - 4, door.width, 4));
    final hazard = Paint()..color = const Color(0xFFF2C230);
    for (var xx = door.left - 8; xx < door.right; xx += 8) {
      c.drawPath(
        Path()
          ..moveTo(xx, door.top)
          ..lineTo(xx + 4, door.top)
          ..lineTo(xx + 8, door.top - 4)
          ..lineTo(xx + 4, door.top - 4)
          ..close(),
        hazard,
      );
    }
    c.restore();
  }

  void _silo(Canvas c, double x, double y, double sw, double sh, bool steel) {
    final body = Rect.fromLTWH(x, y + sw * 0.4, sw, sh - sw * 0.4);
    c.drawRect(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: steel
              ? const [Color(0xFF8D969A), Color(0xFFDDE3E5), Color(0xFF8D969A)]
              : const [Color(0xFF9A6B45), Color(0xFFD0A070), Color(0xFF9A6B45)],
        ).createShader(body),
    );
    c.drawOval(
      Rect.fromLTWH(x, y, sw, sw * 0.8),
      Paint()
        ..color = steel ? const Color(0xFFB8C0C3) : const Color(0xFF6B2E22),
    );
  }

  /// Gehege: Holzzaun auf Gras, später Metallgitter auf Beton.
  void _pen(Canvas c, Rect r) {
    final ground = switch (stage) {
      0 || 1 => const Color(0x3363A33A),
      2 => const Color(0x558A6440),
      _ => const Color(0x55777A76),
    };
    c.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(6)),
      Paint()..color = ground,
    );
    final metal = stage >= 3;
    final post = Paint()
      ..color = metal ? const Color(0xFF9EA6A8) : const Color(0xFF8A5E36);
    final rail = Paint()
      ..color = metal ? const Color(0xFFC6CCCD) : const Color(0xFFB98A55)
      ..strokeWidth = metal ? 1.5 : 2.5
      ..style = PaintingStyle.stroke;
    c.drawRect(r, rail);
    c.drawRect(r.deflate(5), rail..strokeWidth = metal ? 1 : 1.5);
    final step = metal ? 14.0 : 22.0;
    for (var x = r.left; x <= r.right; x += step) {
      c.drawRect(Rect.fromLTWH(x - 1.5, r.top - 4, 3, 9), post);
      c.drawRect(Rect.fromLTWH(x - 1.5, r.bottom - 4, 3, 9), post);
    }
    if (stage >= 4) {
      // Gelbe Fahrspur-Markierung vor dem Gehege
      c.drawLine(
        Offset(r.left, r.bottom + 7),
        Offset(r.right, r.bottom + 7),
        Paint()
          ..color = const Color(0xFFF2C230)
          ..strokeWidth = 2,
      );
    }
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
  bool shouldRepaint(FarmScenePainter old) =>
      old.progress != progress ||
      old.ready != ready ||
      old.time != time ||
      old.stage != stage ||
      old.housings != housings ||
      old.animals != animals;
}

/// Platzhalter-Tiere: kleine Tiere, die im Gehege [pen] auf festen Bahnen
/// herumlaufen. Die richtigen Tiere mit Kollisionen und Geburten ersetzen
/// diese Funktion.
void paintFarmAnimals(Canvas c, Rect pen, int count, double time, int stage) {
  if (count <= 0 || pen.width <= 0 || pen.height <= 0) return;
  final r = _Rng(97);
  final size = math.max(5.0, math.min(11.0, pen.height / 7));
  final body = Paint()..color = const Color(0xFFF6F1E7);
  final shade = Paint()..color = const Color(0x33000000);
  final leg = Paint()
    ..color = const Color(0xFF5A4636)
    ..strokeWidth = 1.4;
  for (var i = 0; i < count; i++) {
    final sx = 0.15 + r.next() * 0.3, sy = 0.2 + r.next() * 0.3;
    final px = r.next() * math.pi * 2, py = r.next() * math.pi * 2;
    final fx = 0.5 + 0.45 * math.sin(time * sx + px);
    final fy = 0.5 + 0.42 * math.sin(time * sy + py);
    final o = Offset(
      pen.left + size + (pen.width - size * 2) * fx,
      pen.top + size + (pen.height - size * 2) * fy,
    );
    final dir = math.cos(time * sx + px) >= 0 ? 1.0 : -1.0;
    final step = math.sin(time * 8 + i) * size * 0.15;
    c.drawOval(
      Rect.fromCenter(
        center: o + Offset(0, size * 0.75),
        width: size * 1.8,
        height: size * 0.4,
      ),
      shade,
    );
    c.drawLine(
      o + Offset(-size * 0.4, 0),
      o + Offset(-size * 0.4 + step, size * 0.7),
      leg,
    );
    c.drawLine(
      o + Offset(size * 0.4, 0),
      o + Offset(size * 0.4 - step, size * 0.7),
      leg,
    );
    c.drawOval(
      Rect.fromCenter(center: o, width: size * 1.6, height: size * 1.05),
      body,
    );
    c.drawCircle(
      o + Offset(dir * size * 0.85, -size * 0.25),
      size * 0.38,
      body,
    );
    c.drawCircle(
      o + Offset(dir * size * 1.0, -size * 0.32),
      size * 0.08,
      Paint()..color = const Color(0xFF1B1512),
    );
  }
}
