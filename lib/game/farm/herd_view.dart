import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'herd.dart';

/// Zeichnet die Herde mit ihren Herzen auf die Weide. Füllt den Platz, den
/// das Elternwidget ihr gibt, und passt das Seitenverhältnis der Herde an.
class HerdView extends StatelessWidget {
  const HerdView({super.key, required this.herd, required this.frame});

  final Herd herd;
  final ValueListenable<int> frame;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxHeight > 0 && box.maxWidth.isFinite) {
            herd.resize(box.maxWidth / box.maxHeight);
          }
          return CustomPaint(
            size: Size.infinite,
            painter: HerdPainter(herd, frame),
          );
        },
      ),
    );
  }
}

class HerdPainter extends CustomPainter {
  HerdPainter(this.herd, Listenable repaint) : super(repaint: repaint);

  final Herd herd;

  @override
  void paint(Canvas c, Size size) {
    final u = size.height;
    if (u <= 0) return;
    final cfg = herd.config;
    final sorted = [...herd.animals]..sort((a, b) => a.y.compareTo(b.y));
    for (final a in sorted) {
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
    c.drawLine(
      Offset(-r * 0.2, r * 0.4),
      Offset(-r * 0.2 + swing, r * 0.9),
      leg,
    );
    c.drawLine(Offset(r * 0.2, r * 0.4), Offset(r * 0.2 - swing, r * 0.9), leg);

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
      c.drawPath(tail, Paint()..color = shade);
    }

    // Körper
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 1.8, height: r * 1.4),
      Paint()..color = body,
    );
    // Flügel
    c.drawOval(
      Rect.fromCenter(
        center: Offset(-r * 0.1, r * 0.05),
        width: r * 0.9,
        height: r * 0.55,
      ),
      Paint()..color = shade,
    );

    // Kopf
    final head = Offset(r * 0.7, -r * 0.55);
    final hr = r * (0.5 + 0.1 * (1 - grown));
    c.drawCircle(head, hr, Paint()..color = body);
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
    // Schnabel
    final beak = Path()
      ..moveTo(head.dx + hr * 0.8, head.dy - hr * 0.2)
      ..lineTo(head.dx + hr * 1.45, head.dy + hr * 0.05)
      ..lineTo(head.dx + hr * 0.8, head.dy + hr * 0.3)
      ..close();
    c.drawPath(beak, Paint()..color = const Color(0xFFF2A12E));
    // Auge, verliebt als kleines Herz
    final eye = head + Offset(hr * 0.3, -hr * 0.15);
    if (love) {
      _heart(c, eye, hr * 0.35, 1);
    } else {
      c.drawCircle(eye, hr * 0.16, Paint()..color = const Color(0xFF1B1512));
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
    c.drawCircle(
      p + Offset(-s * 0.35, -s * 0.35),
      s * 0.14,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: alpha * 0.7),
    );
  }

  @override
  bool shouldRepaint(HerdPainter old) => old.herd != herd;
}
