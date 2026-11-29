import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../strings/farm.dart';
import 'farm/comic.dart';
import 'farm/farm_layout.dart';

/// Das Döner-Tor links am Gehege, mit Rutsche nach unten und Ablage für
/// die fertigen Spieße. Die Spieße selbst sind eigene Widgets
/// ([GateSpitButton]), damit man sie antippen kann.
///
/// Optik je Farmstufe: 0–1 Holzhütte, 2 Blechhütte, ab 3 Stahlkasten.
class GatePainter extends CustomPainter {
  GatePainter({
    required this.layout,
    required this.stage,
    required this.time,
    required this.busy,
    required this.hasSpits,
  });

  final FarmLayout layout;
  final int stage;
  final double time;

  /// Ein Tier ist gerade im Tor: Lampe blinkt, Dampf steigt auf.
  final bool busy;

  /// Am Ausgang liegen Spieße: Hinweis unter der Ablage.
  final bool hasSpits;

  @override
  void paint(Canvas c, Size size) {
    final l = layout;
    final g = l.gate;
    final k = farmStroke(l.size);

    // ---- Rutsche nach unten ----
    final ch = l.chute;
    final pipe = Color(stage >= 2 ? 0xFFB9C2C7 : 0xFFC9A26B);
    comicRect(c, ch, pipe, k);
    shine(
      c,
      Offset(ch.left + ch.width * 0.25, ch.top + 6),
      Offset(ch.left + ch.width * 0.25, ch.bottom - 6),
      k * 0.9,
      0.55,
    );
    final ring = inkPaint(k * 0.7);
    for (var y = ch.top + 14; y < ch.bottom - 6; y += 16) {
      c.drawLine(Offset(ch.left, y), Offset(ch.right, y), ring);
    }

    // ---- Ablage ----
    final tray = l.tray;
    groundShadow(c, tray.shift(Offset(0, k * 2)).inflate(2));
    comicRect(c, tray, const Color(0xFF9AA4AA), k, radius: tray.height / 2);
    final roller = Paint()..color = const Color(0xFF5E666C);
    for (var x = tray.left + 10; x < tray.right - 6; x += 12) {
      c.drawCircle(Offset(x, tray.center.dy), k * 0.9, roller);
    }

    // ---- Torhaus ----
    groundShadow(c, Rect.fromLTWH(g.left - 4, g.bottom - 6, g.width + 8, 12));
    final roofH = (l.stable.height * 0.36).roundToDouble() + k;
    final body = Rect.fromLTRB(g.left, g.top + roofH, g.right, g.bottom);
    final wall = switch (stage) {
      0 || 1 => const Color(0xFFB0703E),
      2 => const Color(0xFF9DA7AD),
      _ => const Color(0xFF6E777D),
    };
    comicRect(c, body, wall, k, radius: k * 2);
    // Bretter oder Bleche
    final seam = inkPaint(k * 0.45, darker(wall, 0.35));
    if (stage <= 1) {
      for (
        var y = body.top + body.height / 5;
        y < body.bottom - 2;
        y += body.height / 5
      ) {
        c.drawLine(Offset(body.left + k, y), Offset(body.right - k, y), seam);
      }
    } else {
      for (
        var x = body.left + body.width / 4;
        x < body.right - 2;
        x += body.width / 4
      ) {
        c.drawLine(Offset(x, body.top + k), Offset(x, body.bottom - k), seam);
      }
      // Nieten
      final rivet = Paint()..color = darker(wall, 0.4);
      for (final y in [body.top + 5 * k / 2, body.bottom - 5 * k / 2]) {
        for (var x = body.left + 6; x < body.right - 4; x += 9) {
          c.drawCircle(Offset(x, y), k * 0.6, rivet);
        }
      }
    }
    // Trichter unten in die Rutsche
    final funnel = Path()
      ..moveTo(body.left + body.width * 0.18, body.bottom - k)
      ..lineTo(body.right - body.width * 0.18, body.bottom - k)
      ..lineTo(l.chute.right + 2, body.bottom + body.height * 0.12)
      ..lineTo(l.chute.left - 2, body.bottom + body.height * 0.12)
      ..close();
    comicPath(c, funnel, darker(pipe, 0.1), k);

    // Dach
    final roof = Path()
      ..moveTo(g.left - k * 3, body.top)
      ..lineTo(g.left + g.width * 0.22, g.top)
      ..lineTo(g.right - g.width * 0.22, g.top)
      ..lineTo(g.right + k * 3, body.top)
      ..close();
    final roofColor = stage <= 1
        ? const Color(0xFFC0392B)
        : stage == 2
        ? const Color(0xFF5E7C8A)
        : const Color(0xFF3B4246);
    comicPath(c, roof, roofColor, k);
    shine(
      c,
      Offset(g.left + g.width * 0.26, g.top + k * 2),
      Offset(g.right - g.width * 0.3, g.top + k * 2),
      k,
      0.45,
    );

    // Tür zum Gehege: rechts in der Wand, auf Höhe der Tür der Herde
    final doorH = math.min(body.height * 0.55, l.pen.height * 0.42);
    final door = Rect.fromLTRB(
      body.right - body.width * 0.42,
      l.door.dy - doorH / 2,
      body.right + k,
      l.door.dy + doorH / 2,
    );
    final arch = Path()
      ..moveTo(door.left, door.bottom)
      ..lineTo(door.left, door.top + door.width * 0.5)
      ..arcToPoint(
        Offset(door.right, door.top + door.width * 0.5),
        radius: Radius.circular(door.width * 0.5),
      )
      ..lineTo(door.right, door.bottom)
      ..close();
    comicPath(c, arch, const Color(0xFF1A100C), k);
    // Streifenvorhang wie im Schlachthof
    final strip = inkPaint(k * 0.9, const Color(0x99C8E0E8));
    for (var i = 1; i < 4; i++) {
      final x = door.left + door.width * i / 4;
      c.drawLine(
        Offset(x, door.top + door.width * 0.35),
        Offset(x, door.bottom - k),
        strip,
      );
    }

    // Lampe über der Tür
    final lamp = Offset(door.center.dx, door.top - k * 3.5);
    final on = busy && (time * 3).floor().isEven;
    if (on) {
      c.drawCircle(lamp, k * 6, Paint()..color = const Color(0x66FFB347));
    }
    comicCircle(
      c,
      lamp,
      k * 2.4,
      on ? const Color(0xFFFFC04D) : const Color(0xFF7A5A3A),
      k * 0.8,
    );

    // Dampf aus dem Dach, solange ein Tier drin ist
    if (busy) {
      for (var i = 0; i < 3; i++) {
        final t = (time * 0.7 + i / 3) % 1;
        final o = Offset(
          g.left + g.width * 0.35 + math.sin(t * 6 + i) * 4,
          g.top - t * g.height * 0.5,
        );
        comicCircle(
          c,
          o,
          k * (2.5 + t * 4),
          Color.fromRGBO(255, 255, 255, 0.85 * (1 - t)),
          k * 0.5 * (1 - t),
        );
      }
    }

    // Schild
    final signH = math.max(13.0, k * 6).roundToDouble();
    final sign = Rect.fromLTWH(
      body.left + k * 3,
      body.top + k * 3,
      body.width - k * 6,
      signH,
    );
    comicRect(c, sign, const Color(0xFFFFD34D), k * 0.8, radius: k * 1.5);
    var fontSize = (sign.height * 0.62).clamp(7.0, 12.0).roundToDouble();
    late TextPainter tp;
    do {
      tp = TextPainter(
        text: TextSpan(
          text: FarmText.gateSign,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
            color: ink,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      fontSize -= 0.5;
    } while (tp.width > sign.width - 2 * k && fontSize > 5);
    tp.paint(
      c,
      Offset(
        (sign.center.dx - tp.width / 2).roundToDouble(),
        (sign.center.dy - tp.height / 2).roundToDouble(),
      ),
    );

    // Hinweis unter der Ablage
    if (hasSpits) {
      final hint = TextPainter(
        text: TextSpan(
          text: FarmText.gateCollect,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: const Color(0xFFFFF3C4),
            shadows: [
              Shadow(color: ink, blurRadius: 0, offset: const Offset(1, 1)),
              Shadow(color: ink, blurRadius: 3),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      hint.paint(
        c,
        Offset(tray.right - hint.width, tray.top - hint.height - 2),
      );
    }
  }

  @override
  bool shouldRepaint(GatePainter old) => true;
}

/// Ein fertiger Spieß auf der Ablage zum Antippen.
class GateSpitButton extends StatelessWidget {
  const GateSpitButton({super.key, required this.time, required this.onTap});

  final double time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: FarmText.gateSpit,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(painter: _SpitPainter(time: time)),
      ),
    );
  }
}

class _SpitPainter extends CustomPainter {
  _SpitPainter({required this.time});

  final double time;

  @override
  void paint(Canvas c, Size s) {
    paintGateSpit(c, Offset(s.width / 2, s.height - 2), s.height - 8, time);
  }

  @override
  bool shouldRepaint(_SpitPainter old) => old.time != time;
}

/// Comic-Dönerspieß, der auf [base] steht und [height] hoch ist.
void paintGateSpit(Canvas c, Offset base, double height, double time) {
  final k = (height / 22).clamp(1.2, 2.6);
  final bob = math.sin(time * 5).abs() * 2;
  final b = base.translate(0, -bob);
  final topY = b.dy - height;
  final rt = height * 0.26, rb = height * 0.13;
  final cx = b.dx;
  final glow = Offset(cx, topY + height * 0.5);
  c.drawCircle(
    glow,
    height * 0.66,
    Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x99FFD34D), Color(0x00FFD34D)],
      ).createShader(Rect.fromCircle(center: glow, radius: height * 0.66)),
  );
  // Spieß
  c.drawLine(Offset(cx, topY - 6), Offset(cx, b.dy + 1), inkPaint(k * 2.2));
  c.drawLine(
    Offset(cx, topY - 6),
    Offset(cx, b.dy + 1),
    inkPaint(k, const Color(0xFFD9DEE2)),
  );
  // Fleisch
  final meat = Path()
    ..moveTo(cx - rt, topY)
    ..quadraticBezierTo(cx, topY - k * 2, cx + rt, topY)
    ..lineTo(cx + rb, b.dy - 3)
    ..quadraticBezierTo(cx, b.dy - 1, cx - rb, b.dy - 3)
    ..close();
  comicPath(c, meat, const Color(0xFFC77A3E), k);
  // Schattenseite und Röstringe
  c.save();
  c.clipPath(meat);
  c.drawRect(
    Rect.fromLTRB(cx + rt * 0.35, topY - 4, cx + rt + 2, b.dy),
    Paint()..color = const Color(0x557A3A16),
  );
  final ringPaint = inkPaint(k * 0.6, const Color(0xAA6A3514));
  for (var i = 1; i < 4; i++) {
    final y = topY + (b.dy - topY) * i / 4;
    c.drawArc(
      Rect.fromCenter(center: Offset(cx, y), width: rt * 2.2, height: k * 3),
      0.2,
      math.pi - 0.4,
      false,
      ringPaint,
    );
  }
  c.restore();
  shine(
    c,
    Offset(cx - rt * 0.55, topY + height * 0.15),
    Offset(cx - rb * 0.6, topY + height * 0.6),
    k * 1.1,
    0.6,
  );
  // Funkeln
  final star = Paint()..color = const Color(0xFFFFF4C2);
  final a = time * 2.4;
  final o = Offset(cx + math.cos(a) * (rt + 5), topY + height * 0.3);
  final sz = 1.2 + (math.sin(time * 5) + 1) * 0.9;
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
