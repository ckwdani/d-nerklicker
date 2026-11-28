import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../strings/farm.dart';
import 'farm_gate.dart';
import 'game_state.dart';

/// Streifen unten auf der Wiese: Tiere laufen in das Tor, am Ende kommen
/// Dönerspieße heraus, die man antippt.
class FarmGateView extends StatelessWidget {
  const FarmGateView({
    super.key,
    required this.game,
    required this.frame,
    required this.onCollect,
  });

  final GameState game;
  final ValueListenable<int> frame;

  /// Wird mit der [GateSpit.id] des angetippten Spießes aufgerufen.
  final void Function(int spitId) onCollect;

  /// Höhe des Streifens, wenn genug Platz ist.
  static const height = 150.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final geo = GateGeometry(
          Size(box.maxWidth, box.maxHeight.isFinite ? box.maxHeight : height),
          game.config.gateOutputCapacity,
        );
        return ValueListenableBuilder<int>(
          valueListenable: frame,
          builder: (context, _, _) {
            final gate = game.gate;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _GatePainter(
                      geo: geo,
                      time: game.time,
                      walkers: [
                        for (final w in gate.walkers) (w.fromX, w.fromY, w.t),
                      ],
                      busy: gate.inside.isNotEmpty,
                    ),
                  ),
                ),
                for (final s in gate.output) _spit(geo, s),
                Positioned(
                  left: geo.gate.left - 6,
                  width: geo.gate.width + 12,
                  top: geo.gate.bottom + 4,
                  child: Text(
                    gate.output.isNotEmpty
                        ? FarmText.gateCollect
                        : gate.walkers.isNotEmpty || gate.inside.isNotEmpty
                        ? FarmText.gateBusy
                        : FarmText.gateIdle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFF3E6D6),
                      shadows: [
                        Shadow(color: Color(0xCC000000), blurRadius: 4),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _spit(GateGeometry geo, GateSpit s) {
    final at = geo.spitPosition(s.slot, s.age);
    return Positioned(
      left: at.dx - 18,
      top: at.dy - 60,
      width: 36,
      height: 64,
      child: Semantics(
        button: true,
        label: FarmText.gateSpit,
        child: GestureDetector(
          key: ValueKey('gate-spit-${s.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => onCollect(s.id),
          child: CustomPaint(
            painter: _SpitPainter(time: game.time + s.id * 0.7),
          ),
        ),
      ),
    );
  }
}

/// Lage von Tor, Weg und Ablage im Streifen. Öffentlich für Tests.
class GateGeometry {
  GateGeometry(this.size, int capacity) : capacity = math.max(1, capacity);

  final Size size;
  final int capacity;

  double get groundY => size.height - 34;

  /// Das Torhaus.
  Rect get gate {
    final w = math.min(108.0, size.width * 0.3);
    final left = size.width * 0.12;
    return Rect.fromLTWH(left, groundY - 86, w, 86);
  }

  /// Hier verschwinden die Tiere im Tor.
  Offset get entrance => Offset(gate.left + gate.width * 0.22, groundY);

  /// Hier kommen die Spieße heraus.
  Offset get exit => Offset(gate.right, groundY);

  double get _slotSpacing {
    final room = size.width - 10 - (gate.right + 22);
    return (room / capacity).clamp(14.0, 32.0);
  }

  /// Platz eines Spießes auf der Ablage.
  Offset slot(int i) {
    final perRow = math.max(
      1,
      ((size.width - 10 - (gate.right + 22)) / _slotSpacing).floor() + 1,
    );
    final row = i ~/ perRow, col = i % perRow;
    return Offset(
      gate.right + 22 + col * _slotSpacing + row * _slotSpacing * 0.5,
      groundY - row * 8,
    );
  }

  /// Position eines Spießes [age] Sekunden nach dem Herauskommen: er rutscht
  /// mit einem kleinen Hüpfer aus dem Tor auf seinen Platz.
  Offset spitPosition(int i, double age) {
    final target = slot(i);
    final k = (age / 0.55).clamp(0.0, 1.0);
    final e = Curves.easeOutCubic.transform(k);
    final hop = math.sin(k * math.pi) * 22;
    return Offset(
      exit.dx + (target.dx - exit.dx) * e,
      target.dy - hop + (1 - e) * 4,
    );
  }

  /// Wo ein Tier auf dem Weg ins Tor gerade ist.
  Offset walkerPosition(double fromX, double fromY, double t) {
    final start = Offset(
      (fromX * size.width).clamp(10.0, size.width - 10),
      (fromY * 0.2) * size.height,
    );
    // Erst nach unten auf den Weg, dann am Boden entlang ins Tor.
    final corner = Offset(entrance.dx - 28, groundY);
    if (t < 0.55) {
      return Offset.lerp(start, corner, t / 0.55)!;
    }
    return Offset.lerp(corner, entrance, (t - 0.55) / 0.45)!;
  }
}

class _GatePainter extends CustomPainter {
  _GatePainter({
    required this.geo,
    required this.time,
    required this.walkers,
    required this.busy,
  });

  final GateGeometry geo;
  final double time;
  final List<(double, double, double)> walkers;
  final bool busy;

  @override
  void paint(Canvas c, Size size) {
    final g = geo.gate;
    final ground = geo.groundY;

    // Trampelpfad zum Tor
    final path = Paint()
      ..color = const Color(0x66C9A877)
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    c.drawLine(
      Offset(geo.entrance.dx - 40, ground + 4),
      Offset(geo.entrance.dx, ground + 4),
      path,
    );

    // Ablage mit Rutsche rechts vom Tor
    final tray = RRect.fromRectAndRadius(
      Rect.fromLTRB(g.right - 2, ground - 2, size.width - 4, ground + 10),
      const Radius.circular(5),
    );
    c.drawRRect(
      tray.shift(const Offset(0, 3)),
      Paint()..color = const Color(0x44000000),
    );
    c.drawRRect(tray, Paint()..color = const Color(0xFF9AA3AA));
    c.drawRRect(
      tray,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF5E666C),
    );
    final roller = Paint()..color = const Color(0xFF6F787E);
    for (var x = g.right + 8; x < size.width - 8; x += 12) {
      c.drawCircle(Offset(x, ground + 4), 2.2, roller);
    }

    // Tiere hinter dem Tor zuerst, damit sie hineinlaufen
    for (final (fx, fy, t) in walkers) {
      final p = geo.walkerPosition(fx, fy, t);
      final fade = t > 0.92 ? (1 - t) / 0.08 : 1.0;
      paintFarmAnimal(c, p, 15, time + fx * 9, alpha: fade.clamp(0.0, 1.0));
    }

    // Torhaus
    c.drawOval(
      Rect.fromLTWH(g.left - 6, ground - 4, g.width + 12, 14),
      Paint()..color = const Color(0x44000000),
    );
    final wallTop = g.top + g.height * 0.28;
    final wall = Rect.fromLTRB(g.left, wallTop, g.right, ground);
    c.drawRect(wall, Paint()..color = const Color(0xFF9C6B3F));
    final plank = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 1;
    for (var y = wallTop + 8; y < ground; y += 8) {
      c.drawLine(Offset(g.left, y), Offset(g.right, y), plank);
    }
    final roof = Path()
      ..moveTo(g.left - 6, wallTop + 2)
      ..lineTo(g.left + g.width * 0.18, g.top)
      ..lineTo(g.right - g.width * 0.18, g.top)
      ..lineTo(g.right + 6, wallTop + 2)
      ..close();
    c.drawPath(roof, Paint()..color = const Color(0xFF5B2E1E));
    c.drawPath(
      roof,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFFF3E6D6),
    );

    // Eingangsbogen links, dunkel
    final arch = Rect.fromLTWH(
      g.left + g.width * 0.06,
      ground - g.height * 0.5,
      g.width * 0.34,
      g.height * 0.5,
    );
    c.drawRRect(
      RRect.fromRectAndCorners(
        arch,
        topLeft: Radius.circular(arch.width / 2),
        topRight: Radius.circular(arch.width / 2),
      ),
      Paint()..color = const Color(0xFF1E1410),
    );
    // Gummilamellen im Eingang wackeln, wenn ein Tier durchgeht
    final strip = Paint()
      ..color = const Color(0x88444C52)
      ..strokeWidth = 3;
    final swing = busy ? math.sin(time * 9) * 3 : 0.0;
    for (var k = 1; k < 4; k++) {
      final x = arch.left + arch.width * k / 4;
      c.drawLine(Offset(x, arch.top + 8), Offset(x + swing, ground - 1), strip);
    }

    // Ausgabeklappe rechts mit Lampe
    final hatch = Rect.fromLTWH(
      g.right - g.width * 0.32,
      ground - g.height * 0.34,
      g.width * 0.26,
      g.height * 0.34,
    );
    c.drawRect(hatch, Paint()..color = const Color(0xFF2A1E18));
    c.drawRect(
      hatch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFB7BEC4),
    );
    final lamp = Offset(hatch.center.dx, hatch.top - 7);
    final on = busy && (time * 3).floor().isEven;
    c.drawCircle(
      lamp,
      4,
      Paint()..color = on ? const Color(0xFFFFB347) : const Color(0xFF6B4A2A),
    );
    if (on) {
      c.drawCircle(lamp, 9, Paint()..color = const Color(0x55FFB347));
    }

    // Schild
    final sign = Rect.fromCenter(
      center: Offset(g.center.dx, wallTop + 2),
      width: g.width * 0.7,
      height: 15,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(sign, const Radius.circular(3)),
      Paint()..color = const Color(0xFF1B1512),
    );
    final tp = TextPainter(
      text: const TextSpan(
        text: FarmText.gateSign,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: Color(0xFFFFD38A),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: sign.width);
    tp.paint(c, sign.center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_GatePainter old) => true;
}

/// Ein fertiger Dönerspieß am Ausgang, glänzend und leicht wippend.
class _SpitPainter extends CustomPainter {
  _SpitPainter({required this.time});

  final double time;

  @override
  void paint(Canvas c, Size s) {
    paintGateSpit(c, Offset(s.width / 2, s.height - 4), s.height - 10, time);
  }

  @override
  bool shouldRepaint(_SpitPainter old) => old.time != time;
}

/// Kleiner Dönerspieß, der auf [base] steht und [height] hoch ist.
void paintGateSpit(Canvas c, Offset base, double height, double time) {
  final bob = math.sin(time * 5).abs() * 2;
  final b = base.translate(0, -bob);
  final topY = b.dy - height;
  final rt = height * 0.24, rb = height * 0.12;
  final cx = b.dx;
  final glow = Offset(cx, topY + height * 0.5);
  c.drawCircle(
    glow,
    height * 0.62,
    Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x88FFD34D), Color(0x00FFD34D)],
      ).createShader(Rect.fromCircle(center: glow, radius: height * 0.62)),
  );
  c.drawLine(
    Offset(cx, topY - 5),
    Offset(cx, b.dy + 2),
    Paint()
      ..color = const Color(0xFFC4CACF)
      ..strokeWidth = 2,
  );
  final meat = Path()
    ..moveTo(cx - rt, topY)
    ..lineTo(cx + rt, topY)
    ..lineTo(cx + rb, b.dy - 2)
    ..lineTo(cx - rb, b.dy - 2)
    ..close();
  c.drawPath(
    meat,
    Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF7A4220),
          Color(0xFFC07A40),
          Color(0xFFC07A40),
          Color(0xFF7A4220),
        ],
        stops: [0, 0.35, 0.55, 1],
      ).createShader(Rect.fromLTRB(cx - rt, topY, cx + rt, b.dy)),
  );
  final ring = Paint()
    ..color = const Color(0x553A1E0C)
    ..strokeWidth = 1
    ..style = PaintingStyle.stroke;
  for (var k = 1; k < 5; k++) {
    final t = k / 5;
    final y = topY + (b.dy - 2 - topY) * t;
    final r = rt + (rb - rt) * t;
    c.drawArc(
      Rect.fromCenter(center: Offset(cx, y), width: r * 2, height: 3),
      0,
      math.pi,
      false,
      ring,
    );
  }
  c.drawOval(
    Rect.fromCenter(center: Offset(cx, topY), width: rt * 2, height: 5),
    Paint()..color = const Color(0xFF7A4220),
  );
  // Funkeln
  final star = Paint()..color = const Color(0xFFFFF4C2);
  final a = time * 2.4;
  final o = Offset(cx + math.cos(a) * (rt + 4), topY + height * 0.35);
  final sz = 1.2 + (math.sin(time * 5) + 1) * 0.8;
  c.drawPath(
    Path()
      ..moveTo(o.dx, o.dy - sz * 2)
      ..lineTo(o.dx + sz * 0.5, o.dy)
      ..lineTo(o.dx, o.dy + sz * 2)
      ..lineTo(o.dx - sz * 0.5, o.dy)
      ..close(),
    star,
  );
}

/// Schlichtes Weidetier (Platzhalter, bis die echten Tierarten kommen):
/// steht mit den Füßen auf [feet], [size] ist die Körperlänge.
void paintFarmAnimal(
  Canvas c,
  Offset feet,
  double size,
  double time, {
  double alpha = 1,
}) {
  final a = (alpha * 255).round();
  Color k(int rgb) => Color((a << 24) | rgb);
  final step = math.sin(time * 10);
  final bodyH = size * 0.55;
  final body = Rect.fromCenter(
    center: feet.translate(0, -size * 0.32 - bodyH / 2 + step.abs()),
    width: size,
    height: bodyH,
  );
  final leg = Paint()
    ..color = k(0x3A2A22)
    ..strokeWidth = size * 0.1
    ..strokeCap = StrokeCap.round;
  for (final (x, ph) in [(0.22, 1.0), (0.78, -1.0)]) {
    final top = Offset(body.left + body.width * x, body.bottom - 1);
    c.drawLine(top, Offset(top.dx + step * ph * 2, feet.dy), leg);
  }
  c.drawOval(body, Paint()..color = k(0xF6F1E8));
  c.drawCircle(
    body.center.translate(-size * 0.12, -bodyH * 0.05),
    bodyH * 0.22,
    Paint()..color = k(0x4A3A30),
  );
  final head = body.centerRight.translate(size * 0.08, -bodyH * 0.25);
  c.drawOval(
    Rect.fromCenter(center: head, width: size * 0.36, height: bodyH * 0.7),
    Paint()..color = k(0xF6F1E8),
  );
  c.drawCircle(
    head.translate(size * 0.05, -bodyH * 0.06),
    size * 0.035,
    Paint()..color = k(0x1B1512),
  );
  c.drawOval(
    Rect.fromCenter(
      center: head.translate(size * 0.12, bodyH * 0.14),
      width: size * 0.14,
      height: bodyH * 0.24,
    ),
    Paint()..color = k(0xF0A7A0),
  );
}
