import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../strings/farm.dart';
import 'farm/comic.dart';
import 'farm/farm_house.dart';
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
                        if (c.truckLevel > 0)
                          _chip(
                            FarmText.trucks(
                              game.farmWarehouse,
                              c.truckSpitsPerSecond,
                              c.truckCostPerSecond,
                              running: game.money > 0,
                            ),
                            const Color(0xFF2B1B14),
                            const Color(0xFFFFD38A),
                            icon: Icons.local_shipping,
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

  Widget _chip(String text, Color bg, Color fg, {IconData? icon}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFF3E6D6), width: 1.5),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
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

/// Boden unter der ganzen Farm: gemähter Rasen in gleichmäßigen Bahnen,
/// ab Stufe 3 Betonplatten. Kein Himmel, kein Horizont; zum Rand hin
/// dunkler, damit die Farm im Fokus steht.
class _MeadowPainter extends CustomPainter {
  const _MeadowPainter({required this.stage});

  final int stage;

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    if (w <= 0 || h <= 0) return;
    final rect = Offset.zero & size;
    if (stage >= 3) {
      c.drawRect(rect, Paint()..color = const Color(0xFFB5B8B1));
      const tile = 48.0;
      final joint = Paint()
        ..color = const Color(0x22000000)
        ..strokeWidth = 1;
      for (var x = tile; x < w; x += tile) {
        c.drawLine(Offset(x + 0.5, 0), Offset(x + 0.5, h), joint);
      }
      for (var y = tile; y < h; y += tile) {
        c.drawLine(Offset(0, y + 0.5), Offset(w, y + 0.5), joint);
      }
    } else {
      c.drawRect(rect, Paint()..color = const Color(0xFF6CBB4E));
      const lane = 28.0;
      final stripe = Paint()..color = const Color(0xFF64B247);
      for (var x = 0.0; x < w; x += lane * 2) {
        c.drawRect(Rect.fromLTWH(x, 0, lane, h), stripe);
      }
      // ein paar Grasbüschel, gleichmäßig verstreut
      final r = _Rng(7);
      final tuft = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF4E9B39);
      const cell = 64.0;
      for (var gy = 0.0; gy < h; gy += cell) {
        for (var gx = 0.0; gx < w; gx += cell) {
          final o = Offset(gx + 10 + r.next() * 44, gy + 10 + r.next() * 44);
          c.drawLine(o, o + const Offset(-3, -6), tuft);
          c.drawLine(o, o + const Offset(0, -8), tuft);
          c.drawLine(o, o + const Offset(3, -6), tuft);
        }
      }
    }
    c.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, 0.1),
          radius: 1.0,
          colors: [Color(0x00000000), Color(0x00000000), Color(0x55000000)],
          stops: [0, 0.6, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_MeadowPainter old) => old.stage != stage;
}

/// Farmhaus, Stall und Gehege. Das Tor zeichnet [GatePainter].
///
/// Optikstufen ([stage], siehe `FarmText.industryStageNames`): 0 Bauernhof,
/// 1 Hof mit Stallungen, 2 Großstall, 3 Mastbetrieb, 4 Fleischfabrik. Haus,
/// Stall und Zaun wechseln dabei Farben und Material.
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

  /// Mehr Boxen zeichnet der Stall nicht; weitere Ausbaustufen zählen nur
  /// für die Kapazität.
  static const maxDrawnHousings = 12;

  @override
  void paint(Canvas c, Size s) {
    if (s.width <= 0 || s.height <= 0) return;
    final k = farmStroke(layout.size);
    paintFarmHouse(c, layout.house, stage, time, k);
    _pen(c, layout.pen, k);
    paintStable(
      c,
      layout.stable,
      stage,
      housings.clamp(1, maxDrawnHousings),
      time,
      k,
    );
  }

  /// Gehege von oben: Boden, Schatten unter dem Stall, Zaun rechts und
  /// unten mit Pfosten genau in den Ecken.
  void _pen(Canvas c, Rect r, double k) {
    final ground = switch (stage) {
      0 || 1 => const Color(0xFF93CB5E),
      2 => const Color(0xFFCDAE78),
      _ => const Color(0xFFA6A89F),
    };
    c.drawRect(r, Paint()..color = ground);
    final rr = _Rng(5);
    if (stage <= 2) {
      final mark = Paint()..color = darker(ground, 0.08);
      for (var i = 0; i < 6; i++) {
        c.drawOval(
          Rect.fromCenter(
            center: Offset(
              r.left + r.width * (0.1 + rr.next() * 0.8),
              r.top + r.height * (0.25 + rr.next() * 0.55),
            ),
            width: r.height * 0.5,
            height: r.height * 0.16,
          ),
          mark,
        );
      }
    } else {
      final drain = Paint()..color = const Color(0x33000000);
      for (var x = r.left + 40; x < r.right - 20; x += 80) {
        c.drawRect(
          Rect.fromLTWH(x.roundToDouble(), r.center.dy.roundToDouble(), 18, 3),
          drain,
        );
      }
    }
    // Schatten unter dem Stall
    final shade = Rect.fromLTWH(r.left, r.top, r.width, 8);
    c.drawRect(
      shade,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x40000000), Color(0x00000000)],
        ).createShader(shade),
    );

    // Zaun
    final metal = stage >= 3;
    final rail = metal ? const Color(0xFFD5DBDD) : const Color(0xFFC98E52);
    final post = metal ? const Color(0xFF8E979B) : const Color(0xFF8A5530);
    final t = k * 3; // Breite einer Latte
    final bottom = Rect.fromLTRB(r.left, r.bottom - t, r.right, r.bottom);
    final right = Rect.fromLTRB(r.right - t, r.top, r.right, r.bottom);
    comicRect(c, right, rail, k);
    comicRect(c, bottom, rail, k);
    final ps = t + k * 2; // Pfosten sind quadratisch
    void postAt(Offset o) => comicRect(
      c,
      Rect.fromCenter(center: o, width: ps, height: ps),
      post,
      k,
      radius: k,
    );
    // gleichmäßige Abstände, Pfosten an beiden Enden
    final cy = bottom.center.dy, cx = right.center.dx;
    final x0 = r.left + ps / 2;
    final xs = math.max(1, ((cx - x0) / 44).round());
    for (var i = 0; i <= xs; i++) {
      postAt(Offset((x0 + (cx - x0) * i / xs).roundToDouble(), cy));
    }
    final ys = math.max(1, ((cy - r.top) / 44).round());
    for (var i = 1; i < ys; i++) {
      postAt(Offset(cx, (r.top + (cy - r.top) * i / ys).roundToDouble()));
    }
  }

  @override
  bool shouldRepaint(FarmScenePainter old) =>
      old.time != time ||
      old.stage != stage ||
      old.housings != housings ||
      old.layout.size != layout.size;
}

/// Der Stall: ein langes Gebäude auf dem Gehege mit einer Box je
/// Behausung ([bays]). Jede Box hat ihre Tür zum Gehege; alle Boxen sind
/// gleich breit, die Trennbalken liegen auf ganzen Pixeln.
void paintStable(Canvas c, Rect r, int stage, int bays, double time, double k) {
  final fine = math.max(1.0, k / 2);
  final wood = stage <= 1;
  final wallColor = switch (stage) {
    0 || 1 => const Color(0xFFD9503B),
    2 => const Color(0xFFB65A3C),
    _ => const Color(0xFFBFC4C1),
  };
  final roofColor = switch (stage) {
    0 || 1 => const Color(0xFF7E2F23),
    2 => const Color(0xFF5C7A8A),
    3 => const Color(0xFF4A5257),
    _ => const Color(0xFF353B3E),
  };
  final beam = darker(wallColor, 0.3);
  final roofH = (r.height * 0.36).roundToDouble();
  final wall = Rect.fromLTRB(r.left, r.top + roofH, r.right, r.bottom);

  // Wand
  c.drawRect(wall, Paint()..color = wallColor);
  if (wood) {
    final plank = Paint()
      ..strokeWidth = fine
      ..color = darker(wallColor, 0.14);
    for (var x = wall.left + 6; x < wall.right; x += 6) {
      c.drawLine(
        Offset(x.roundToDouble() + 0.5, wall.top),
        Offset(x.roundToDouble() + 0.5, wall.bottom),
        plank,
      );
    }
  }
  // Boxen mit Türen
  final bw = wall.width / bays;
  final doorH = (wall.height * 0.78).roundToDouble();
  final doorW = math.min(bw * 0.62, doorH * 1.0).roundToDouble();
  for (var i = 0; i < bays; i++) {
    final l = (wall.left + bw * i).roundToDouble();
    final rr = (wall.left + bw * (i + 1)).roundToDouble();
    final cx = ((l + rr) / 2).roundToDouble();
    final door = Rect.fromLTRB(
      cx - (doorW / 2).roundToDouble(),
      wall.bottom - doorH,
      cx + (doorW / 2).roundToDouble(),
      wall.bottom,
    );
    if (stage <= 2) {
      comicRect(c, door, darker(wallColor, 0.12), k);
      final trim = inkPaint(fine * 1.5, const Color(0xFFFFF4E4));
      final d = door.deflate(k + fine);
      c.drawRect(d, trim);
      c.drawLine(d.topLeft, d.bottomRight, trim);
      c.drawLine(d.topRight, d.bottomLeft, trim);
    } else {
      comicRect(c, door, const Color(0xFF7E878B), k);
      final slat = Paint()
        ..strokeWidth = fine
        ..color = const Color(0x66000000);
      for (var y = door.top + 4; y < door.bottom - 1; y += 4) {
        c.drawLine(
          Offset(door.left + k, y.roundToDouble() + 0.5),
          Offset(door.right - k, y.roundToDouble() + 0.5),
          slat,
        );
      }
      // gelb-schwarze Warnkante
      c.drawRect(
        Rect.fromLTRB(
          door.left + k / 2,
          door.top + k / 2,
          door.right - k / 2,
          door.top + k / 2 + 2,
        ),
        Paint()..color = const Color(0xFFF2C230),
      );
    }
    if (i > 0) {
      c.drawRect(
        Rect.fromLTRB(l - k, wall.top, l + k, wall.bottom),
        Paint()..color = beam,
      );
      c.drawLine(Offset(l, wall.top), Offset(l, wall.bottom), inkPaint(fine));
    }
  }
  c.drawRect(wall.deflate(k / 2), inkPaint(k));

  // Dach: Pultdach mit Überstand, darauf je Box ein Lüfter ab Stufe 3
  final roof = Rect.fromLTRB(r.left, r.top, r.right + k, r.top + roofH + k);
  comicRect(c, roof, roofColor, k);
  final rib = Paint()
    ..strokeWidth = fine
    ..color = lighter(roofColor, 0.25);
  if (stage <= 1) {
    for (final f in [0.4, 0.72]) {
      final y = (roof.top + roof.height * f).roundToDouble() + 0.5;
      c.drawLine(Offset(roof.left + k, y), Offset(roof.right - k, y), rib);
    }
  } else {
    for (var x = roof.left + 8; x < roof.right - 4; x += 8) {
      c.drawLine(
        Offset(x.roundToDouble() + 0.5, roof.top + k),
        Offset(x.roundToDouble() + 0.5, roof.bottom - k),
        rib,
      );
    }
  }
  c.drawLine(
    Offset(roof.left + k, roof.top + k * 1.5),
    Offset(roof.right - k, roof.top + k * 1.5),
    inkPaint(fine, const Color(0x55FFFFFF)),
  );
  if (stage >= 3) {
    final fr = math.min(roofH * 0.38, bw * 0.2);
    for (var i = 0; i < bays; i++) {
      final fc = Offset(
        (r.left + bw * (i + 0.5)).roundToDouble(),
        (roof.center.dy).roundToDouble(),
      );
      comicCircle(c, fc, fr, const Color(0xFF55606A), fine * 1.5);
      final a = time * 6 + i;
      final blade = inkPaint(fine, const Color(0xFFE2E6E4));
      for (var q = 0; q < 2; q++) {
        final d =
            Offset(
              math.cos(a + q * math.pi / 2),
              math.sin(a + q * math.pi / 2),
            ) *
            fr *
            0.7;
        c.drawLine(fc + d, fc - d, blade);
      }
    }
  }
}
