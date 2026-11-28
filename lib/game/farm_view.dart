import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../strings/farm.dart';
import 'farm/comic.dart';
import 'farm/farm_layout.dart';
import 'farm/herd_view.dart';
import 'farm_gate_view.dart';
import 'game_state.dart';

/// Die Wiese mit der einen Farm im Comic-Look. Oben die Behausungen (eine
/// je Ausbaustufe), darunter das Gehege mit den wuselnden Tieren, links
/// direkt daran das Döner-Tor. Nach einiger Zeit läuft jedes Tier durch die
/// Tür hinein, unten fällt ein Dönerspieß auf die Ablage, den man antippt.
/// Je produktiver die Farm, desto industrieller sieht alles aus
/// ([GameConfig.farmIndustryStage]).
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

  /// Ein Spieß am Tor wurde angetippt (mit seiner Id).
  final void Function(int spitId) onCollect;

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
        final waiting = game.farmWaiting;
        final next = game.farmNextAnimalIn;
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
                child: Column(
                  children: [
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _chip(
                          FarmText.stageName(stage),
                          const Color(0xFF2B1B14),
                          const Color(0xFFB8F08F),
                        ),
                        _chip(
                          FarmText.animals(
                            game.farmAnimals,
                            c.farmAnimalCapacity,
                          ),
                          const Color(0xFF2B1B14),
                          const Color(0xFFF3E6D6),
                        ),
                        _chip(
                          waiting
                              ? FarmText.waiting
                              : next == null
                              ? FarmText.breeding
                              : FarmText.nextAnimal(next.ceil()),
                          waiting
                              ? const Color(0xFFE0703A)
                              : const Color(0xFF2B1B14),
                          const Color(0xFFF3E6D6),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Semantics(
                        label: FarmText.status(
                          game.farmAnimals,
                          c.farmAnimalCapacity,
                          waiting: waiting,
                        ),
                        child: LayoutBuilder(
                          builder: (context, box) =>
                              _scene(FarmLayout(box.biggest), stage),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _scene(FarmLayout l, int stage) {
    final c = game.config;
    final gate = game.gate;
    final inner = l.penInner;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            key: const ValueKey('farm-scene'),
            painter: FarmScenePainter(
              layout: l,
              stage: stage,
              housings: c.housingCount,
              time: game.time,
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: GatePainter(
                layout: l,
                stage: stage,
                time: game.time,
                busy: gate.inside.isNotEmpty,
                hasSpits: gate.output.isNotEmpty,
              ),
            ),
          ),
        ),
        // Die Tiere wuseln im Gehege, die Tür des Tors ist am linken Rand.
        Positioned.fromRect(
          rect: inner,
          child: HerdView(
            herd: game.herd,
            frame: frame,
            animalTier: c.animalTier,
            doorY: (l.door.dy - inner.top) / inner.height,
          ),
        ),
        for (final s in gate.output) _spit(l, s.id, s.slot, s.age),
      ],
    );
  }

  Widget _spit(FarmLayout l, int id, int slot, double age) {
    final at = l.spitPosition(slot, age);
    final h = l.spitHeight + 12;
    final w = h * 0.7;
    return Positioned(
      left: at.dx - w / 2,
      top: at.dy - h + 2,
      width: w,
      height: h,
      child: GateSpitButton(
        key: ValueKey('gate-spit-$id'),
        time: game.time + id * 0.7,
        onTap: () => onCollect(id),
      ),
    );
  }

  Widget _chip(String text, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFF3E6D6), width: 1.5),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w900,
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

/// Hintergrund im Comic-Look: Himmel, Hügel und Wiese mit dicken Konturen,
/// ruhig gehalten und zum Rand hin abgedunkelt, damit die Farm im Fokus
/// steht. Ab Stufe 3 wird alles grauer, in der Fleischfabrik hängt Smog.
class _MeadowPainter extends CustomPainter {
  const _MeadowPainter({required this.stage});

  final int stage;

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    if (w <= 0 || h <= 0) return;
    final r = _Rng(11);
    final horizon = h * 0.22;
    final grey = stage >= 3;

    // Himmel
    final sky = Rect.fromLTWH(0, 0, w, horizon + 10);
    c.drawRect(
      sky,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: grey
              ? const [Color(0xFF8C9AA3), Color(0xFFC9CCC4)]
              : const [Color(0xFF4FB3F0), Color(0xFFBFE8FF)],
        ).createShader(sky),
    );
    // Sonne mit Strahlen
    if (stage < 4) {
      final sun = Offset(w * 0.82, horizon * 0.42);
      final sr = math.min(horizon * 0.2, 26.0);
      final ray = inkPaint(3, const Color(0xFFFFD84A));
      for (var i = 0; i < 10; i++) {
        final a = i * math.pi / 5;
        c.drawLine(
          sun + Offset(math.cos(a), math.sin(a)) * sr * 1.35,
          sun + Offset(math.cos(a), math.sin(a)) * sr * 1.75,
          ray,
        );
      }
      comicCircle(c, sun, sr, const Color(0xFFFFE15A), 2.5);
    }
    for (final (cx, cy, k) in [
      (0.16, 0.38, 1.0),
      (0.5, 0.24, 0.8),
      (0.95, 0.75, 0.7),
    ]) {
      _cloud(
        c,
        Offset(w * cx, horizon * cy),
        math.min(horizon * 0.13, 20.0) * k,
        stage >= 4 ? const Color(0xFFB8B8B0) : const Color(0xFFFFFFFF),
      );
    }

    // Hügel mit Konturen
    _hill(
      c,
      w,
      horizon - h * 0.03,
      h * 0.03,
      2.0,
      0.4,
      grey ? const Color(0xFF8E9A86) : const Color(0xFF7CC46A),
      h,
    );
    _hill(
      c,
      w,
      horizon + h * 0.01,
      h * 0.025,
      3.0,
      1.3,
      grey ? const Color(0xFF7C8A70) : const Color(0xFF5DAE4A),
      h,
    );

    // Wiese: eine ruhige Fläche mit wenigen Grasbüscheln und Blumen
    final meadow = Rect.fromLTWH(0, horizon + h * 0.02, w, h);
    c.drawRect(
      meadow,
      Paint()..color = grey ? const Color(0xFF7E8A6E) : const Color(0xFF5FAE44),
    );
    final tuft = grey ? const Color(0xFF6A7660) : const Color(0xFF4A9636);
    for (var i = 0; i < 34; i++) {
      final y = meadow.top + 14 + r.next() * (h - meadow.top - 14);
      final x = r.next() * w;
      final k = 0.8 + (y - meadow.top) / h;
      _tuft(c, Offset(x, y), 6 * k, tuft);
    }
    if (stage <= 2) {
      const petals = [Color(0xFFFFFFFF), Color(0xFFFFE15A), Color(0xFFFF8FB8)];
      final flowers = 18 - stage * 6;
      for (var i = 0; i < flowers; i++) {
        final y = meadow.top + 20 + r.next() * (h - meadow.top - 20);
        final x = r.next() * w;
        _flower(c, Offset(x, y), 3.2, petals[(r.next() * 3).floor()]);
      }
    }
    if (stage >= 4) {
      // Smogschwaden
      for (var i = 0; i < 4; i++) {
        _cloud(
          c,
          Offset(w * (0.1 + i * 0.28), horizon * (0.7 + (i % 2) * 0.3)),
          math.min(horizon * 0.18, 26.0),
          const Color(0xCC8A877A),
        );
      }
    }

    // Vignette: Ränder dunkler, Blick zur Mitte auf die Farm
    final rect = Offset.zero & size;
    c.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.25),
          radius: 0.95,
          colors: const [
            Color(0x00000000),
            Color(0x00000000),
            Color(0x66000000),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );
  }

  void _cloud(Canvas c, Offset o, double s, Color color) {
    final p = Path()
      ..addOval(Rect.fromCircle(center: o, radius: s))
      ..addOval(
        Rect.fromCircle(
          center: o + Offset(s * 0.95, s * 0.25),
          radius: s * 0.75,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: o + Offset(-s * 0.95, s * 0.3),
          radius: s * 0.65,
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(o.dx - s * 1.5, o.dy, o.dx + s * 1.65, o.dy + s * 0.95),
          Radius.circular(s * 0.47),
        ),
      );
    final merged = Path.combine(PathOperation.union, p, Path());
    comicPath(c, merged, color, 2.2);
  }

  void _tuft(Canvas c, Offset o, double s, Color color) {
    final p = Path()
      ..moveTo(o.dx - s, o.dy)
      ..lineTo(o.dx - s * 0.6, o.dy - s * 1.1)
      ..lineTo(o.dx - s * 0.2, o.dy - s * 0.35)
      ..lineTo(o.dx + s * 0.1, o.dy - s * 1.4)
      ..lineTo(o.dx + s * 0.4, o.dy - s * 0.35)
      ..lineTo(o.dx + s * 0.85, o.dy - s * 1.0)
      ..lineTo(o.dx + s, o.dy)
      ..close();
    comicPath(c, p, color, 1.6);
  }

  void _flower(Canvas c, Offset o, double s, Color color) {
    for (var a = 0; a < 5; a++) {
      final ang = a * math.pi * 2 / 5;
      comicCircle(
        c,
        o + Offset(math.cos(ang), math.sin(ang)) * s,
        s * 0.75,
        color,
        1.1,
      );
    }
    comicCircle(c, o, s * 0.6, const Color(0xFFF2A21E), 1.1);
  }

  void _hill(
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
    final path = Path()..moveTo(-4, y(0));
    for (var x = 0.0; x <= w + 6; x += 6) {
      path.lineTo(x, y(x));
    }
    path
      ..lineTo(w + 6, h)
      ..lineTo(-4, h)
      ..close();
    comicPath(c, path, color, 2.5);
  }

  @override
  bool shouldRepaint(_MeadowPainter old) => old.stage != stage;
}

/// Die Farm im Comic-Look: ein Hof als Bühne, oben die Behausungen, darunter
/// das Gehege. Das Tor zeichnet [GatePainter].
///
/// Optikstufen ([stage], siehe `FarmText.industryStageNames`):
/// 0 rote Holzscheunen, 1 Scheunen mit Silos, 2 Großställe mit Blechdach,
/// 3 graue Mastställe mit Lüftern, 4 Betonhallen mit Schornsteinen.
class FarmScenePainter extends CustomPainter {
  FarmScenePainter({
    required this.layout,
    required this.stage,
    required this.housings,
    required this.time,
  });

  final FarmLayout layout;
  final int stage;
  final int housings;
  final double time;

  /// Breiteste Behausung in Pixeln.
  static const double maxHousingWidth = 150;

  /// Spalten für [n] Behausungen.
  static int columnsFor(int n) => n <= 3
      ? math.max(1, n)
      : n <= 8
      ? 4
      : 6;

  double get _k => (layout.size.width / 160).clamp(1.8, 3.0);

  @override
  void paint(Canvas c, Size s) {
    if (s.width <= 0 || s.height <= 0) return;
    _yard(c);

    // ---- Behausungen ----
    final area = layout.housings;
    final n = math.max(1, housings);
    final cols = columnsFor(n);
    final rows = (n / cols).ceil();
    final cellW = math.min(area.width / cols, maxHousingWidth);
    final left = area.left + (area.width - cellW * cols) / 2;
    final cellH = math.min(area.height / rows, cellW * 0.9);
    final top = area.bottom - cellH * rows;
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
    _pen(c, layout.pen);
  }

  /// Der Hof: eine Bühne mit Kontur, auf der die ganze Farm steht.
  void _yard(Canvas c) {
    final y = layout.yard;
    final rr = RRect.fromRectAndRadius(y, const Radius.circular(36));
    c.drawRRect(
      rr.shift(const Offset(0, 6)),
      Paint()..color = const Color(0x33000000),
    );
    final fill = switch (stage) {
      0 || 1 => const Color(0xFFA8D86E),
      2 => const Color(0xFFD9BE8A),
      _ => const Color(0xFFB9BAB2),
    };
    comicPath(c, Path()..addRRect(rr), fill, _k * 1.2);
    // Helle Kante oben
    c.drawLine(
      Offset(y.left + 40, y.top + _k * 2.5),
      Offset(y.right - 40, y.top + _k * 2.5),
      inkPaint(_k, Color.fromRGBO(255, 255, 255, 0.35)),
    );
    if (stage >= 3) {
      // Betonfugen
      final joint = inkPaint(_k * 0.5, const Color(0x33000000));
      for (var x = y.left + 50; x < y.right; x += 64) {
        c.drawLine(Offset(x, y.top + 8), Offset(x, y.bottom), joint);
      }
    }
  }

  void _housing(Canvas c, double x, double y, double bw, double bh, int i) {
    switch (stage) {
      case 0:
        _barn(c, x, y, bw * 0.8, bh);
        _hayBale(c, Offset(x + bw * 0.91, y + bh * 0.86), bw * 0.08);
      case 1:
        _barn(c, x, y, bw * 0.76, bh);
        _silo(c, x + bw * 0.8, y + bh * 0.1, bw * 0.18, bh * 0.9, false);
      case 2:
        _shed(c, x, y, bw * 0.78, bh);
        _silo(c, x + bw * 0.81, y + bh * 0.04, bw * 0.18, bh * 0.96, true);
      case 3:
        _hall(c, x, y, bw, bh, i);
      default:
        _factory(c, x, y, bw, bh, i);
    }
  }

  double _stroke(double bw) => (bw / 34).clamp(1.4, 2.8);

  /// Rote Holzscheune mit Mansarddach (Stufe 0 und 1).
  void _barn(Canvas c, double x, double y, double bw, double bh) {
    final k = _stroke(bw);
    groundShadow(c, Rect.fromLTWH(x - 2, y + bh - 4, bw + 4, 8));
    final wallTop = y + bh * 0.42;
    final wall = Rect.fromLTWH(x, wallTop, bw, y + bh - wallTop);
    comicRect(c, wall, const Color(0xFFE0533D), k);
    final plank = inkPaint(k * 0.45, const Color(0x55601A10));
    for (var px = x + bw / 6; px < x + bw - 2; px += bw / 6) {
      c.drawLine(Offset(px, wallTop + k), Offset(px, wall.bottom - k), plank);
    }
    // Mansarddach
    final roof = Path()
      ..moveTo(x - k * 2, wallTop + k)
      ..lineTo(x + bw * 0.12, y + bh * 0.16)
      ..lineTo(x + bw / 2, y)
      ..lineTo(x + bw * 0.88, y + bh * 0.16)
      ..lineTo(x + bw + k * 2, wallTop + k)
      ..close();
    comicPath(c, roof, const Color(0xFF8C2F25), k);
    shine(
      c,
      Offset(x + bw * 0.14, y + bh * 0.19),
      Offset(x + bw * 0.45, y + bh * 0.04),
      k,
      0.4,
    );
    // Heuboden-Luke
    comicRect(
      c,
      Rect.fromCenter(
        center: Offset(x + bw / 2, y + bh * 0.27),
        width: bw * 0.2,
        height: bh * 0.13,
      ),
      const Color(0xFF3A2016),
      k * 0.8,
    );
    // Tor mit weißem X
    final door = Rect.fromLTWH(
      x + bw * 0.27,
      wall.top + wall.height * 0.28,
      bw * 0.46,
      wall.height * 0.72,
    );
    comicRect(c, door, const Color(0xFFB83A2A), k);
    final trim = inkPaint(k * 1.1, const Color(0xFFFFF4E4));
    c.drawRect(door.deflate(k * 1.2), trim);
    c.drawLine(
      door.topLeft + Offset(k, k),
      door.bottomRight - Offset(k, k),
      trim,
    );
    c.drawLine(
      door.topRight + Offset(-k, k),
      door.bottomLeft + Offset(k, -k),
      trim,
    );
  }

  /// Blechdach-Großstall (Stufe 2).
  void _shed(Canvas c, double x, double y, double bw, double bh) {
    final k = _stroke(bw);
    groundShadow(c, Rect.fromLTWH(x - 2, y + bh - 4, bw + 4, 8));
    final wallTop = y + bh * 0.36;
    final wall = Rect.fromLTWH(x, wallTop, bw, y + bh - wallTop);
    comicRect(c, wall, const Color(0xFFCC6A45), k);
    final roof = Path()
      ..moveTo(x - k * 2, wallTop + k)
      ..lineTo(x + bw * 0.18, y + bh * 0.08)
      ..lineTo(x + bw * 0.82, y + bh * 0.08)
      ..lineTo(x + bw + k * 2, wallTop + k)
      ..close();
    comicPath(c, roof, const Color(0xFFA7B4BB), k);
    final rib = inkPaint(k * 0.45, const Color(0x66000000));
    for (var i = 1; i < 8; i++) {
      final rx = x + bw * i / 8;
      c.drawLine(Offset(rx, y + bh * 0.11), Offset(rx, wallTop - k), rib);
    }
    final door = Rect.fromLTWH(
      x + bw * 0.3,
      wall.top + wall.height * 0.25,
      bw * 0.4,
      wall.height * 0.75,
    );
    comicRect(c, door, const Color(0xFF6E5A4C), k);
    for (final fx in [0.07, 0.77]) {
      comicRect(
        c,
        Rect.fromLTWH(x + bw * fx, wall.top + 5, bw * 0.16, wall.height * 0.22),
        const Color(0xFFBFE6F5),
        k * 0.8,
      );
    }
  }

  /// Grauer Maststall mit Lüftern auf dem Dach (Stufe 3).
  void _hall(Canvas c, double x, double y, double bw, double bh, int i) {
    final k = _stroke(bw);
    groundShadow(c, Rect.fromLTWH(x - 2, y + bh - 4, bw + 4, 8));
    final wallTop = y + bh * 0.32;
    final wall = Rect.fromLTWH(x, wallTop, bw, y + bh - wallTop);
    comicRect(c, wall, const Color(0xFFC3C8C4), k);
    comicRect(
      c,
      Rect.fromLTWH(x - k, wallTop - bh * 0.09, bw + 2 * k, bh * 0.09),
      const Color(0xFF6F7779),
      k,
    );
    final fans = math.max(1, (bw / 28).floor());
    for (var f = 0; f < fans; f++) {
      final fc = Offset(x + bw * (f + 0.5) / fans, wallTop - bh * 0.18);
      final r = math.min(bh * 0.09, bw / fans * 0.3);
      comicCircle(c, fc, r, const Color(0xFF55606A), k * 0.8);
      final blade = inkPaint(k * 0.8, const Color(0xFFE2E6E4));
      final a = time * 5 + i + f;
      for (var q = 0; q < 2; q++) {
        final ang = a + q * math.pi / 2;
        final d = Offset(math.cos(ang), math.sin(ang)) * r * 0.75;
        c.drawLine(fc + d, fc - d, blade);
      }
    }
    final slit = Paint()..color = const Color(0xFF3B4244);
    for (var s = 0; s < 6; s++) {
      c.drawRect(
        Rect.fromLTWH(
          x + bw * (0.05 + s * 0.155),
          wall.top + 5,
          bw * 0.1,
          k * 1.5,
        ),
        slit,
      );
    }
    final door = Rect.fromLTWH(
      x + bw * 0.35,
      wall.top + wall.height * 0.35,
      bw * 0.3,
      wall.height * 0.65,
    );
    comicRect(c, door, const Color(0xFF8A9294), k);
    final line = inkPaint(k * 0.4, const Color(0x55000000));
    for (var yy = door.top + 4; yy < door.bottom - 2; yy += 4) {
      c.drawLine(Offset(door.left + k, yy), Offset(door.right - k, yy), line);
    }
  }

  /// Betonhalle mit Schornstein, Rauch und Warnstreifen (Stufe 4).
  void _factory(Canvas c, double x, double y, double bw, double bh, int i) {
    final k = _stroke(bw);
    groundShadow(c, Rect.fromLTWH(x - 2, y + bh - 4, bw + 4, 8));
    final wallTop = y + bh * 0.42;
    final wall = Rect.fromLTWH(x, wallTop, bw, y + bh - wallTop);
    final roof = Path()..moveTo(x, wallTop);
    const teeth = 3;
    for (var t = 0; t < teeth; t++) {
      final x0 = x + bw * t / teeth, x1 = x + bw * (t + 1) / teeth;
      roof
        ..lineTo(x0, wallTop - bh * 0.15)
        ..lineTo(x1, wallTop);
    }
    roof.close();
    comicPath(c, roof, const Color(0xFF5E6466), k);
    final chimney = Rect.fromLTWH(
      x + bw * 0.76,
      y + bh * 0.04,
      bw * 0.12,
      wallTop - y - bh * 0.04,
    );
    comicRect(c, chimney, const Color(0xFFA0503A), k);
    c.drawRect(
      Rect.fromLTWH(
        chimney.left + k,
        chimney.top + 5,
        chimney.width - 2 * k,
        k * 2,
      ),
      Paint()..color = const Color(0xFFF0EADA),
    );
    for (var p = 0; p < 3; p++) {
      final t = (time * 0.4 + p / 3 + i * 0.13) % 1;
      comicCircle(
        c,
        Offset(chimney.center.dx + t * bw * 0.14, chimney.top - t * bh * 0.32),
        bw * (0.04 + t * 0.06),
        Color.fromARGB((200 * (1 - t)).round(), 120, 120, 116),
        k * 0.6 * (1 - t),
      );
    }
    comicRect(c, wall, const Color(0xFF9A9E9B), k);
    final door = Rect.fromLTWH(
      x + bw * 0.3,
      wall.top + wall.height * 0.3,
      bw * 0.4,
      wall.height * 0.7,
    );
    comicRect(c, door, const Color(0xFF3F4445), k);
    c.save();
    c.clipRect(Rect.fromLTWH(door.left, door.top - 5, door.width, 5));
    final hazard = Paint()..color = const Color(0xFFF2C230);
    for (var xx = door.left - 8; xx < door.right; xx += 8) {
      c.drawPath(
        Path()
          ..moveTo(xx, door.top)
          ..lineTo(xx + 4, door.top)
          ..lineTo(xx + 8, door.top - 5)
          ..lineTo(xx + 4, door.top - 5)
          ..close(),
        hazard,
      );
    }
    c.restore();
  }

  void _silo(Canvas c, double x, double y, double sw, double sh, bool steel) {
    final k = _stroke(sw * 4);
    final body = Rect.fromLTWH(x, y + sw * 0.45, sw, sh - sw * 0.45);
    comicRect(
      c,
      body,
      steel ? const Color(0xFFC9D1D4) : const Color(0xFFCE9A62),
      k,
    );
    shine(
      c,
      Offset(body.left + sw * 0.28, body.top + 4),
      Offset(body.left + sw * 0.28, body.bottom - 4),
      k,
      0.5,
    );
    comicOval(
      c,
      Rect.fromLTWH(x - k * 0.5, y, sw + k, sw * 0.9),
      steel ? const Color(0xFFDDE3E5) : const Color(0xFF8C2F25),
      k,
    );
  }

  /// Gehege: Holzzaun auf Erde, später Metallgitter auf Beton. Die linke
  /// Seite ist die Wand des Tors.
  void _pen(Canvas c, Rect r) {
    final k = _k;
    final ground = switch (stage) {
      0 || 1 => const Color(0xFF8FC75A),
      2 => const Color(0xFFC7A46E),
      _ => const Color(0xFFA3A49C),
    };
    comicRect(c, r, ground, k, radius: 10);
    // ein paar Matschflecken für den Bauernhof
    if (stage <= 2) {
      final mud = Paint()..color = darker(ground, 0.12);
      final rr = _Rng(5);
      for (var i = 0; i < 5; i++) {
        c.drawOval(
          Rect.fromCenter(
            center: Offset(
              r.left + r.width * (0.15 + rr.next() * 0.75),
              r.top + r.height * (0.2 + rr.next() * 0.6),
            ),
            width: r.width * 0.12,
            height: r.height * 0.12,
          ),
          mud,
        );
      }
    }
    final metal = stage >= 3;
    final railColor = metal ? const Color(0xFFD0D6D8) : const Color(0xFFC48A4E);
    final postColor = metal ? const Color(0xFF9EA6A8) : const Color(0xFF8E5A2E);
    // Zaunlatten oben, rechts und unten
    for (final dy in [r.top, r.bottom]) {
      c.drawLine(
        Offset(r.left + 6, dy),
        Offset(r.right, dy),
        inkPaint(k * 3.2),
      );
      c.drawLine(
        Offset(r.left + 6, dy),
        Offset(r.right, dy),
        inkPaint(k * 1.6, railColor),
      );
    }
    c.drawLine(
      Offset(r.right, r.top),
      Offset(r.right, r.bottom),
      inkPaint(k * 3.2),
    );
    c.drawLine(
      Offset(r.right, r.top),
      Offset(r.right, r.bottom),
      inkPaint(k * 1.6, railColor),
    );
    final step = metal ? 18.0 : 26.0;
    final pw = k * 2.6, ph = k * 6;
    for (var x = r.left + step; x <= r.right + 1; x += step) {
      for (final dy in [r.top, r.bottom]) {
        comicRect(
          c,
          Rect.fromCenter(center: Offset(x, dy), width: pw, height: ph),
          postColor,
          k * 0.7,
          radius: k * 0.6,
        );
      }
    }
    for (var y = r.top + step; y < r.bottom; y += step) {
      comicRect(
        c,
        Rect.fromCenter(center: Offset(r.right, y), width: ph, height: pw),
        postColor,
        k * 0.7,
        radius: k * 0.6,
      );
    }
  }

  void _hayBale(Canvas c, Offset o, double r) {
    final k = _stroke(r * 10);
    groundShadow(
      c,
      Rect.fromCenter(
        center: o + Offset(0, r * 0.9),
        width: r * 2.6,
        height: r * 0.6,
      ),
    );
    comicRect(
      c,
      Rect.fromCenter(center: o, width: r * 2.2, height: r * 1.7),
      const Color(0xFFF2C94C),
      k,
      radius: r * 0.4,
    );
    final band = inkPaint(k * 0.7, const Color(0xFFB88A2A));
    for (final dx in [-0.4, 0.4]) {
      c.drawLine(
        o + Offset(r * dx, -r * 0.8),
        o + Offset(r * dx, r * 0.8),
        band,
      );
    }
  }

  @override
  bool shouldRepaint(FarmScenePainter old) =>
      old.time != time ||
      old.stage != stage ||
      old.housings != housings ||
      old.layout.size != layout.size;
}
