import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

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
      label: ready > 0
          ? 'Farm ${i + 1}: $ready Spieß fertig, antippen zum Einsammeln'
          : 'Farm ${i + 1}: wächst noch',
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
                  ready > 0 ? 'Abholen!' : _clock(left!),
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

  static String _clock(int s) =>
      '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

class _MeadowPainter extends CustomPainter {
  const _MeadowPainter();

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    // Himmel oben, Wiese darunter.
    c.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.22),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF8CC8F0), Color(0xFFCDE9F7)],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.22)),
    );
    // Hügel am Horizont
    final hills = Path()..moveTo(0, h * 0.22);
    for (var x = 0.0; x <= w; x += 8) {
      hills.lineTo(x, h * 0.2 - math.sin(x / w * math.pi * 3) * h * 0.03);
    }
    hills
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    c.drawPath(hills, Paint()..color = const Color(0xFF6FA548));
    c.drawRect(
      Rect.fromLTWH(0, h * 0.24, w, h * 0.76),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF79B24E), Color(0xFF4F8A2E)],
        ).createShader(Rect.fromLTWH(0, h * 0.24, w, h * 0.76)),
    );
    // Grasbüschel, fest verteilt
    final grass = Paint()
      ..color = const Color(0xFF3F7424)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    var seed = 11;
    double next() {
      seed = (seed * 16807) % 2147483647;
      return seed / 2147483647;
    }

    for (var i = 0; i < 160; i++) {
      final x = next() * w, y = h * 0.25 + next() * h * 0.75;
      c.drawLine(Offset(x, y), Offset(x - 3, y - 7), grass);
      c.drawLine(Offset(x, y), Offset(x + 3, y - 8), grass);
    }
  }

  @override
  bool shouldRepaint(_MeadowPainter old) => false;
}

/// Eine Farm: kleine Scheune und ein Acker, auf dem ein Spieß wächst.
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
    final p = Paint();
    // Acker
    final field = RRect.fromRectAndRadius(
      Rect.fromLTWH(4, s.height * 0.45, s.width - 8, s.height * 0.5),
      const Radius.circular(10),
    );
    c.drawRRect(field, p..color = const Color(0xFF7A5230));
    p
      ..color = const Color(0xFF5E3D22)
      ..strokeWidth = 3;
    for (var k = 1; k < 4; k++) {
      final y = field.top + field.height * k / 4;
      c.drawLine(Offset(field.left + 8, y), Offset(field.right - 8, y), p);
    }
    // Scheune links hinten
    final bx = 8.0, by = s.height * 0.12, bw = s.width * 0.34;
    final bh = s.height * 0.36;
    c.drawPath(
      Path()
        ..moveTo(bx - 3, by + bh * 0.35)
        ..lineTo(bx + bw / 2, by)
        ..lineTo(bx + bw + 3, by + bh * 0.35)
        ..close(),
      Paint()..color = const Color(0xFF5A2A20),
    );
    c.drawRect(
      Rect.fromLTWH(bx, by + bh * 0.33, bw, bh * 0.67),
      Paint()..color = const Color(0xFFB23A2A),
    );
    c.drawRect(
      Rect.fromLTWH(bx + bw * 0.32, by + bh * 0.6, bw * 0.36, bh * 0.4),
      Paint()..color = const Color(0xFFF3E6D6),
    );

    // Wachsender Spieß auf dem Acker
    final cx = s.width * 0.66, base = field.top + field.height * 0.62;
    final grow = Curves.easeOut.transform(progress.clamp(0.0, 1.0));
    final bounce = ready ? math.sin(time * 6).abs() * 4 : 0.0;
    final hgt = 16 + grow * (s.height * 0.62);
    final top = base - hgt - bounce;
    final rt = 7 + grow * 13, rb = 4 + grow * 7;
    if (ready) {
      c.drawCircle(
        Offset(cx, top + hgt * 0.5),
        hgt * 0.62,
        Paint()
          ..shader =
              RadialGradient(
                colors: const [Color(0x99FFD34D), Color(0x00FFD34D)],
              ).createShader(
                Rect.fromCircle(
                  center: Offset(cx, top + hgt * 0.5),
                  radius: hgt * 0.62,
                ),
              ),
      );
    }
    // Stange
    c.drawLine(
      Offset(cx, top - 6),
      Offset(cx, base - bounce + 4),
      Paint()
        ..color = const Color(0xFFB5BBC0)
        ..strokeWidth = 2.5,
    );
    final meat = Path()
      ..moveTo(cx - rt, top)
      ..lineTo(cx + rt, top)
      ..lineTo(cx + rb, base - bounce)
      ..lineTo(cx - rb, base - bounce)
      ..close();
    final cooked = Color.lerp(
      const Color(0xFFE0A08A),
      const Color(0xFF9A5A2C),
      grow,
    )!;
    c.drawPath(meat, Paint()..color = cooked);
    final ring = Paint()
      ..color = const Color(0x553A1E0C)
      ..strokeWidth = 1.2;
    for (var k = 1; k < 6; k++) {
      final t = k / 6;
      final y = top + (base - bounce - top) * t;
      final r = rt + (rb - rt) * t;
      c.drawLine(Offset(cx - r, y), Offset(cx + r, y), ring);
    }
  }

  @override
  bool shouldRepaint(_FarmPainter old) =>
      old.progress != progress || old.ready != ready || old.time != time;
}
