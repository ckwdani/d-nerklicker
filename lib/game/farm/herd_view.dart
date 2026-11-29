import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'comic.dart';
import 'herd.dart';

/// Zeichnet die Herde mit ihren Herzen auf die Weide. Füllt den Platz, den
/// das Elternwidget ihr gibt, und passt das Seitenverhältnis der Herde an.
class HerdView extends StatelessWidget {
  const HerdView({
    super.key,
    required this.herd,
    required this.frame,
    this.animalTier = 0,
    this.doorY,
  });

  final Herd herd;
  final ValueListenable<int> frame;

  /// Tierart der Farm (`GameConfig.animalTier`): 0 = Huhn, ab 1 Rinder.
  final int animalTier;

  /// Höhe der Tortür am linken Rand, als Anteil der Gehegehöhe.
  final double? doorY;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxHeight > 0 && box.maxWidth.isFinite) {
            herd.resize(box.maxWidth / box.maxHeight);
          }
          if (doorY != null) herd.doorY = doorY!;
          return CustomPaint(
            size: Size.infinite,
            painter: HerdPainter(herd, frame, animalTier: animalTier),
          );
        },
      ),
    );
  }
}

class HerdPainter extends CustomPainter {
  HerdPainter(this.herd, Listenable repaint, {this.animalTier = 0})
    : super(repaint: repaint);

  final Herd herd;
  final int animalTier;

  /// Fellfarben der Rinder je Tierart (Fell, Flecken): Rind, Kobe-Rind,
  /// Wagyu A5, Goldwagyu, Mondkalb.
  static const _cowColors = [
    (Color(0xFFF4EEE4), Color(0xFF3A2A22)),
    (Color(0xFF6B4A36), Color(0xFF3A2418)),
    (Color(0xFF2E2622), Color(0xFF15100E)),
    (Color(0xFFF1C64B), Color(0xFFB8862A)),
    (Color(0xFFC9D6F2), Color(0xFF7C8DC4)),
  ];

  @override
  void paint(Canvas c, Size size) {
    final u = size.height;
    if (u <= 0) return;
    final cfg = herd.config;
    final sorted = [...herd.animals]..sort((a, b) => a.y.compareTo(b.y));
    for (final a in sorted) {
      // Wer ins Tor läuft, verschwindet in der Tür.
      final fade = a.leaving
          ? (a.x / (cfg.bodyRadius * 2)).clamp(0.0, 1.0)
          : 1.0;
      if (fade <= 0.05) continue;
      if (fade < 1) {
        c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, fade));
      }
      _animal(c, a, u);
      if (fade < 1) c.restore();
    }
    for (final h in herd.hearts) {
      if (h.age < 0) continue;
      final t = h.age / cfg.heartLife;
      final alpha = t < 0.2 ? t / 0.2 : 1 - (t - 0.2) / 0.8;
      _heart(
        c,
        Offset(h.x * u, h.y * u),
        cfg.bodyRadius * u * 0.9 * h.size * (0.7 + 0.3 * math.min(1, t * 4)),
        alpha.clamp(0.0, 1.0),
      );
    }
  }

  void _animal(Canvas c, Animal a, double u) {
    final cfg = herd.config;
    {
      if (animalTier > 0) {
        final colors = _cowColors[(animalTier - 1).clamp(0, 4)];
        _cow(
          c,
          Offset(a.x * u, a.y * u),
          cfg.bodyRadius * u * a.scale(cfg),
          fur: colors.$1,
          spots: colors.$2,
          left: math.cos(a.heading) < 0,
          step: a.standing ? 0 : a.step / cfg.bodyRadius,
          love: a.inLove > 0,
          seed: a.id,
        );
        return;
      }
      _chicken(
        c,
        Offset(a.x * u, a.y * u),
        cfg.bodyRadius * u * a.scale(cfg),
        grown: math.min(1.0, a.age / cfg.growTime),
        left: math.cos(a.heading) < 0,
        step: a.standing ? 0 : a.step / cfg.bodyRadius,
        love: a.inLove > 0,
      );
    }
  }

  /// Ein Huhn von der Seite. Jungtiere sind gelbe Küken und werden mit dem
  /// Alter weiß.
  void _chicken(
    Canvas c,
    Offset p,
    double r, {
    required double grown,
    required bool left,
    required double step,
    required bool love,
  }) {
    c.save();
    c.translate(p.dx, p.dy);
    if (left) c.scale(-1, 1);
    final k = math.max(1.2, r * 0.13);

    // Schatten
    c.drawOval(
      Rect.fromCenter(
        center: Offset(0, r * 0.9),
        width: r * 2,
        height: r * 0.5,
      ),
      Paint()..color = const Color(0x33000000),
    );

    // Beine
    final leg = Paint()
      ..color = const Color(0xFFE59A2B)
      ..strokeWidth = math.max(1, r * 0.12)
      ..strokeCap = StrokeCap.round;
    final swing = math.sin(step * 2.2) * r * 0.25;
    final legInk = inkPaint(leg.strokeWidth + k * 1.4)
      ..strokeCap = StrokeCap.round;
    for (final p in [leg, legInk].reversed) {
      c.drawLine(
        Offset(-r * 0.2, r * 0.4),
        Offset(-r * 0.2 + swing, r * 0.9),
        p,
      );
      c.drawLine(Offset(r * 0.2, r * 0.4), Offset(r * 0.2 - swing, r * 0.9), p);
    }

    final body = Color.lerp(
      const Color(0xFFFFD84A),
      const Color(0xFFFBF7EE),
      grown,
    )!;
    final shade = Color.lerp(
      const Color(0xFFE8B930),
      const Color(0xFFD9D0C0),
      grown,
    )!;
    final bob = step == 0 ? 0.0 : math.sin(step * 4.4).abs() * r * 0.06;
    c.translate(0, -bob);

    // Schwanzfedern (nur ausgewachsen)
    if (grown > 0.6) {
      final tail = Path()
        ..moveTo(-r * 0.7, -r * 0.1)
        ..lineTo(-r * 1.15, -r * 0.65)
        ..lineTo(-r * 0.95, r * 0.05)
        ..close();
      comicPath(c, tail, shade, k);
    }

    // Körper
    comicOval(
      c,
      Rect.fromCenter(center: Offset.zero, width: r * 1.8, height: r * 1.4),
      body,
      k,
    );
    // Flügel
    comicOval(
      c,
      Rect.fromCenter(
        center: Offset(-r * 0.1, r * 0.05),
        width: r * 0.9,
        height: r * 0.55,
      ),
      shade,
      k * 0.7,
    );

    // Kopf
    final head = Offset(r * 0.7, -r * 0.55);
    final hr = r * (0.5 + 0.1 * (1 - grown));
    if (grown > 0.6) {
      // Kamm und Kehllappen
      final comb = Paint()..color = const Color(0xFFD8342C);
      c.drawCircle(head + Offset(-hr * 0.2, -hr * 0.95), hr * 0.3, comb);
      c.drawCircle(head + Offset(hr * 0.25, -hr * 0.9), hr * 0.27, comb);
      c.drawOval(
        Rect.fromCenter(
          center: head + Offset(hr * 0.65, hr * 0.65),
          width: hr * 0.3,
          height: hr * 0.5,
        ),
        comb,
      );
    }
    comicCircle(c, head, hr, body, k);
    shine(
      c,
      head + Offset(-hr * 0.5, -hr * 0.3),
      head + Offset(-hr * 0.1, -hr * 0.65),
      k * 0.8,
      0.6,
    );
    // Schnabel
    final beak = Path()
      ..moveTo(head.dx + hr * 0.8, head.dy - hr * 0.2)
      ..lineTo(head.dx + hr * 1.45, head.dy + hr * 0.05)
      ..lineTo(head.dx + hr * 0.8, head.dy + hr * 0.3)
      ..close();
    comicPath(c, beak, const Color(0xFFF2A12E), k * 0.7);
    // Auge, verliebt als kleines Herz
    final eye = head + Offset(hr * 0.3, -hr * 0.15);
    if (love) {
      _heart(c, eye, hr * 0.35, 1);
    } else {
      c.drawCircle(eye, hr * 0.16, Paint()..color = const Color(0xFF1B1512));
    }
    c.restore();
  }

  /// Ein Rind von der Seite. Kälber haben einen größeren Kopf.
  void _cow(
    Canvas c,
    Offset p,
    double r, {
    required Color fur,
    required Color spots,
    required bool left,
    required double step,
    required bool love,
    required int seed,
  }) {
    c.save();
    c.translate(p.dx, p.dy);
    if (left) c.scale(-1, 1);
    final k = math.max(1.2, r * 0.12);

    c.drawOval(
      Rect.fromCenter(
        center: Offset(0, r * 0.95),
        width: r * 2.4,
        height: r * 0.5,
      ),
      Paint()..color = const Color(0x33000000),
    );
    // Beine
    final leg = Paint()
      ..color = Color.lerp(fur, const Color(0xFF000000), 0.35)!
      ..strokeWidth = math.max(1.5, r * 0.22)
      ..strokeCap = StrokeCap.round;
    final swing = math.sin(step * 2.2) * r * 0.22;
    final legInk = inkPaint(leg.strokeWidth + k * 1.4)
      ..strokeCap = StrokeCap.round;
    for (final p in [legInk, leg]) {
      for (final (x, s) in [
        (-0.7, 1.0),
        (-0.45, -1.0),
        (0.45, 1.0),
        (0.7, -1.0),
      ]) {
        c.drawLine(
          Offset(r * x, r * 0.2),
          Offset(r * x + swing * s, r * 0.9),
          p,
        );
      }
    }
    final bob = step == 0 ? 0.0 : math.sin(step * 4.4).abs() * r * 0.05;
    c.translate(0, -bob);
    // Schwanz
    c.drawLine(
      Offset(-r * 1.05, -r * 0.2),
      Offset(-r * 1.25, r * 0.35),
      Paint()
        ..color = spots
        ..strokeWidth = math.max(1, r * 0.1)
        ..strokeCap = StrokeCap.round,
    );
    // Körper mit Flecken
    final body = Rect.fromCenter(
      center: Offset.zero,
      width: r * 2.3,
      height: r * 1.25,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(r * 0.55)),
      Paint()..color = fur,
    );
    final bodyInk = RRect.fromRectAndRadius(body, Radius.circular(r * 0.55));
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(body, Radius.circular(r * 0.55)));
    final spot = Paint()..color = spots;
    final rnd = math.Random(seed);
    for (var k = 0; k < 3; k++) {
      c.drawOval(
        Rect.fromCenter(
          center: Offset(
            (rnd.nextDouble() - 0.5) * r * 1.8,
            (rnd.nextDouble() - 0.5) * r * 0.9,
          ),
          width: r * (0.4 + rnd.nextDouble() * 0.4),
          height: r * (0.3 + rnd.nextDouble() * 0.3),
        ),
        spot,
      );
    }
    c.restore();
    c.drawRRect(bodyInk, inkPaint(k));
    shine(c, Offset(-r * 0.6, -r * 0.42), Offset(r * 0.3, -r * 0.48), k, 0.45);
    // Kopf mit Schnauze und Hörnern
    final head = Offset(r * 1.2, -r * 0.45);
    final hr = r * 0.5;
    comicOval(
      c,
      Rect.fromCenter(center: head, width: hr * 1.8, height: hr * 1.6),
      fur,
      k,
    );
    comicOval(
      c,
      Rect.fromCenter(
        center: head + Offset(hr * 0.55, hr * 0.4),
        width: hr * 1.0,
        height: hr * 0.75,
      ),
      const Color(0xFFF2A6A6),
      k * 0.8,
    );
    final horn = Paint()
      ..color = const Color(0xFFEDE3CC)
      ..strokeWidth = math.max(1, hr * 0.18)
      ..strokeCap = StrokeCap.round;
    c.drawLine(
      head + Offset(-hr * 0.3, -hr * 0.7),
      head + Offset(-hr * 0.55, -hr * 1.1),
      horn,
    );
    c.drawLine(
      head + Offset(hr * 0.2, -hr * 0.75),
      head + Offset(hr * 0.35, -hr * 1.15),
      horn,
    );
    final eye = head + Offset(hr * 0.1, -hr * 0.2);
    if (love) {
      _heart(c, eye, hr * 0.35, 1);
    } else {
      c.drawCircle(eye, hr * 0.15, Paint()..color = const Color(0xFF1B1512));
    }
    c.restore();
  }

  void _heart(Canvas c, Offset p, double s, double alpha) {
    final path = Path()
      ..moveTo(p.dx, p.dy + s * 0.9)
      ..cubicTo(
        p.dx - s * 1.4,
        p.dy - s * 0.1,
        p.dx - s * 0.7,
        p.dy - s * 1.1,
        p.dx,
        p.dy - s * 0.4,
      )
      ..cubicTo(
        p.dx + s * 0.7,
        p.dy - s * 1.1,
        p.dx + s * 1.4,
        p.dy - s * 0.1,
        p.dx,
        p.dy + s * 0.9,
      )
      ..close();
    c.drawPath(
      path,
      Paint()..color = const Color(0xFFFF4F86).withValues(alpha: alpha),
    );
    c.drawPath(
      path,
      inkPaint(math.max(1, s * 0.16), ink.withValues(alpha: alpha)),
    );
    c.drawCircle(
      p + Offset(-s * 0.35, -s * 0.35),
      s * 0.14,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: alpha * 0.7),
    );
  }

  @override
  bool shouldRepaint(HerdPainter old) =>
      old.herd != herd || old.animalTier != animalTier;
}
