import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'game_state.dart';

/// Kleiner deterministischer Zufall, damit die Bude bei jeder Größe gleich schmuddelig ist.
class _Lcg {
  _Lcg(this.seed);
  int seed;
  double next() {
    seed = (seed * 16807) % 2147483647;
    return seed / 2147483647;
  }
}

/// Zeichnet den statischen Hintergrund einmal in ein [ui.Picture].
///
/// [ingredients] Zutaten aus der Zutatenbar stehen vorn auf dem Tresen
/// (siehe Upgrade „Bessere Zutaten“). [renovation] ist die Stufe von
/// „Bude renovieren“: 0 = Schmuddelbude, 5 = Döner-Palast.
ui.Picture buildShopBackground(
  ShopLayout g, {
  int ingredients = 0,
  int renovation = 0,
}) {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final w = g.size.width, h = g.size.height;
  final r = _Lcg(7);
  final p = Paint();

  final ts = math.max(34.0, math.min(w, h) / 12);
  if (renovation >= 3) {
    _fancyWall(c, g, renovation, r);
  } else {
    // Fliesenwand
    c.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      p
        ..color = renovation >= 2
            ? const Color(0xFFF1F1EC)
            : const Color(0xFFDDD5C3),
    );
    for (var y = 0.0; y < g.counter; y += ts) {
      for (var x = 0.0; x < w; x += ts) {
        final v = renovation >= 2
            ? (240 + r.next() * 8).round()
            : (212 + r.next() * 14 - y / h * 30).round();
        p.color = Color.fromARGB(255, v, v - 6, v - 18);
        c.drawRect(Rect.fromLTWH(x + 1.5, y + 1.5, ts - 3, ts - 3), p);
      }
    }
    final grout = Paint()
      ..color = renovation >= 2
          ? const Color(0xFFB9BDC0)
          : const Color(0xFF9C907A)
      ..strokeWidth = 2;
    for (var y = 0.0; y < g.counter; y += ts) {
      c.drawLine(Offset(0, y), Offset(w, y), grout);
    }
    for (var x = 0.0; x < w; x += ts) {
      c.drawLine(Offset(x, 0), Offset(x, g.counter), grout);
    }

    // Fett und Schmutz
    for (var i = 0; i < const [38, 10, 0][renovation]; i++) {
      final x = r.next() * w, y = r.next() * g.counter, s = 10 + r.next() * 70;
      final a = 0.10 + r.next() * 0.15;
      c.drawRect(
        Rect.fromLTWH(x - s, y - s, s * 2, s * 2),
        Paint()
          ..shader = ui.Gradient.radial(Offset(x, y), s, [
            Color.fromRGBO(120, 85, 40, a),
            const Color.fromRGBO(120, 85, 40, 0),
          ]),
      );
    }

    // Fettschleier rund um den Grill
    c.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(g.cx, g.top),
          g.rt * 4,
          [
            Color.fromRGBO(70, 45, 20, const [.35, .15, .05][renovation]),
            const Color.fromRGBO(70, 45, 20, 0),
          ],
          const [0.25, 1],
        ),
    );

    // Fettläufer
    final drip = Paint()..color = const Color.fromRGBO(110, 75, 30, .25);
    for (var i = 0; i < (renovation == 0 ? 14 : 0); i++) {
      final x = r.next() * w, y = r.next() * g.counter * 0.7;
      drip.strokeWidth = 1 + r.next() * 2.5;
      c.drawLine(
        Offset(x, y),
        Offset(x + (r.next() - .5) * 4, y + 20 + r.next() * 80),
        drip,
      );
    }
  }

  // Grillgehäuse hinter dem Spieß
  final grill = g.skewerZone;
  final gy = grill.top;
  c.drawRRect(
    RRect.fromRectAndRadius(grill, const Radius.circular(10)),
    p..color = const Color(0xFF3A3836),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(grill.deflate(6), const Radius.circular(7)),
    p..color = const Color(0xFF55524E),
  );

  // Menütafel
  final mw = math.min(w * 0.94, 900.0);
  final mx = (w - mw) / 2, my = h * 0.02 + 76;
  final mh = math.min(math.max(54.0, h * 0.1), gy - 8 - my);
  if (w > 300 && mh >= 44) {
    final board = RRect.fromRectAndRadius(
      Rect.fromLTWH(mx, my, mw, mh),
      const Radius.circular(8),
    );
    c.drawRRect(board, p..color = const Color(0xFF1C1A1A));
    c.drawRRect(
      board,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = renovation >= 4
            ? const Color(0xFFD4AF37)
            : const Color(0xFF4A4040),
    );
    const items = [
      ['Döner', '6,00'],
      ['Dürüm', '6,50'],
      ['Lahmacun', '4,50'],
      ['Ayran', '1,50'],
    ];
    final fs = math.min(20.0, mw / 26);
    for (var i = 0; i < items.length; i++) {
      final x = mx + mw * (i + 0.5) / items.length;
      // Eine Lampe flackert schon länger nicht mehr.
      final nameColor = i == 2 && renovation == 0
          ? const Color(0xFFA89F7F)
          : const Color(0xFFFFF1C9);
      _text(c, items[i][0], Offset(x, my + mh * 0.34), fs, nameColor);
      _text(
        c,
        '${items[i][1]} €',
        Offset(x, my + mh * 0.7),
        fs,
        const Color(0xFFF0A23A),
      );
    }
  }

  // Theke
  c.drawRect(
    Rect.fromLTWH(0, g.counter, w, h - g.counter),
    p
      ..color = const [
        Color(0xFF8E2B22),
        Color(0xFF8E2B22),
        Color(0xFF9A2E24),
        Color(0xFF5A3420),
        Color(0xFF1E1E22),
        Color(0xFF1F3B2F),
      ][renovation.clamp(0, 5)],
  );
  if (renovation >= 5) {
    _veins(
      c,
      Rect.fromLTWH(0, g.counter, w, h - g.counter),
      r,
      const Color(0x33FFFFFF),
    );
  }
  for (var x = 0.0; x < w; x += ts) {
    p.color = Color.fromRGBO(0, 0, 0, 0.05 + r.next() * 0.08);
    c.drawRect(Rect.fromLTWH(x, g.counter, 1.5, h), p);
  }
  c.drawRect(
    Rect.fromLTWH(0, g.counter - 14, w, 30),
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, g.counter - 14),
        Offset(0, g.counter + 16),
        switch (renovation) {
          3 => const [Color(0xFFB07A48), Color(0xFF8A5A34), Color(0xFF5E3A20)],
          4 ||
          5 => const [Color(0xFFF6E27A), Color(0xFFD4AF37), Color(0xFF8C6B1F)],
          _ => const [Color(0xFFD9DCDE), Color(0xFF9EA3A7), Color(0xFF5E6266)],
        },
        const [0, .5, 1],
      ),
  );
  final scratch = Paint()
    ..color = const Color.fromRGBO(255, 255, 255, .25)
    ..strokeWidth = 1;
  for (var i = 0; i < (renovation <= 1 ? 40 : 0); i++) {
    final x = r.next() * w;
    c.drawLine(
      Offset(x, g.counter - 12 + r.next() * 20),
      Offset(x + 20 + r.next() * 50, g.counter - 12 + r.next() * 20),
      scratch,
    );
  }

  // Soßenflaschen
  final bx = math.min(w * 0.14, g.cx - g.rt * 2.2);
  if (bx > 30) {
    _bottle(
      c,
      bx,
      g.counter - 14,
      const Color(0xFFF4F1E8),
      const Color(0xFFCFC9B8),
    );
    _bottle(
      c,
      bx + 34,
      g.counter - 14,
      const Color(0xFFD33B2A),
      const Color(0xFF9E2416),
    );
  }

  // Abtropfschale
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(g.cx - g.rt * 1.2, g.counter - 30, g.rt * 2.4, 18),
      const Radius.circular(5),
    ),
    p..color = const Color(0xFF6D7276),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(g.cx - g.rt * 1.1, g.counter - 28, g.rt * 2.2, 7),
      const Radius.circular(3),
    ),
    p..color = const Color(0xFF4B3220),
  );

  if (ingredients > 0) _ingredientBar(c, g, ingredients, r);

  return rec.endRecording();
}

/// Kühltheke vorn im Tresen: Edelstahlwanne mit Gastro-Behältern, von oben.
void _ingredientBar(Canvas c, ShopLayout g, int count, _Lcg r) {
  final w = g.size.width, h = g.size.height;
  final front = h - g.counter - 16;
  final ih = math.min(62.0, front * 0.42);
  if (ih < 18) return;
  final iw = math.min(70.0, math.min(ih * 1.15, (w - 24) / count - 6));
  const gap = 6.0;
  final total = count * iw + (count - 1) * gap;
  final x0 = g.cx - total / 2, y0 = g.counter + 22;
  // Wanne
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(x0 - 8, y0 - 6, total + 16, ih + 12),
      const Radius.circular(6),
    ),
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, y0 - 6),
        Offset(0, y0 + ih + 6),
        const [Color(0xFFC9CDD0), Color(0xFF7D8388)],
      ),
  );
  for (var i = 0; i < count; i++) {
    final rect = Rect.fromLTWH(x0 + i * (iw + gap), y0, iw, ih);
    c.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      Paint()..color = const Color(0xFF5E6266),
    );
    final inner = rect.deflate(3);
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(inner, const Radius.circular(3)));
    _fillIngredient(c, i, inner, r);
    c.restore();
  }
}

void _fillIngredient(Canvas c, int kind, Rect a, _Lcg r) {
  final p = Paint();
  final s = math.min(a.width, a.height);
  switch (kind) {
    case 0: // Salat: grüne Streifen
      c.drawRect(a, p..color = const Color(0xFF4E8A2E));
      p
        ..strokeWidth = math.max(1.5, s / 16)
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 26; i++) {
        final x = a.left + r.next() * a.width, y = a.top + r.next() * a.height;
        final ang = r.next() * math.pi;
        final l = s * (0.15 + r.next() * 0.25);
        p.color = r.next() < .5
            ? const Color(0xFF9BD46A)
            : const Color(0xFFD8EFB0);
        c.drawLine(
          Offset(x, y),
          Offset(x + math.cos(ang) * l, y + math.sin(ang) * l),
          p,
        );
      }
    case 1: // Tomaten: Scheiben
      c.drawRect(a, p..color = const Color(0xFFA8261C));
      for (var i = 0; i < 9; i++) {
        final o = Offset(
          a.left + r.next() * a.width,
          a.top + r.next() * a.height,
        );
        final rad = s * (0.16 + r.next() * 0.06);
        c.drawCircle(o, rad, p..color = const Color(0xFFE0402F));
        c.drawCircle(o, rad * 0.62, p..color = const Color(0xFFF0806A));
        p.color = const Color(0xFFF6D27A);
        for (var k = 0; k < 3; k++) {
          final ang = k * tau / 3 + r.next();
          c.drawCircle(
            o + Offset(math.cos(ang), math.sin(ang)) * rad * 0.35,
            rad * 0.1,
            p,
          );
        }
      }
    case 2: // Gurken: Scheiben mit dunkler Schale
      c.drawRect(a, p..color = const Color(0xFF3F6B2A));
      for (var i = 0; i < 11; i++) {
        final o = Offset(
          a.left + r.next() * a.width,
          a.top + r.next() * a.height,
        );
        final rad = s * (0.13 + r.next() * 0.04);
        c.drawCircle(o, rad, p..color = const Color(0xFF2F5A1E));
        c.drawCircle(o, rad * 0.82, p..color = const Color(0xFFCFE6A4));
        c.drawCircle(o, rad * 0.35, p..color = const Color(0xFFB4D488));
      }
    default: // Saucen: cremige Oberfläche mit Wirbel
      const sauces = [
        [Color(0xFFF4F0E2), Color(0xFFDCD5BE), Color(0x00000000)],
        [Color(0xFFD8452A), Color(0xFFB02E18), Color(0xFF7A1A0C)],
        [Color(0xFFEDEFD9), Color(0xFFCFD7B0), Color(0xFF4F8A34)],
      ];
      final col = sauces[(kind - 3) % sauces.length];
      c.drawRect(a, p..color = col[0]);
      final swirl = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, s / 14)
        ..color = col[1];
      for (var k = 1; k <= 3; k++) {
        c.drawArc(
          Rect.fromCenter(
            center: a.center,
            width: a.width * k / 3.6,
            height: a.height * k / 3.6,
          ),
          r.next() * tau,
          math.pi * 1.4,
          false,
          swirl,
        );
      }
      if (col[2].a > 0) {
        // Kräuter oder Chiliflocken
        p.color = col[2];
        for (var i = 0; i < 18; i++) {
          c.drawCircle(
            Offset(a.left + r.next() * a.width, a.top + r.next() * a.height),
            math.max(0.8, s / 28),
            p,
          );
        }
      }
      // Glanzpunkt
      c.drawOval(
        Rect.fromCenter(
          center: a.topLeft + Offset(a.width * .3, a.height * .3),
          width: a.width * .25,
          height: a.height * .12,
        ),
        Paint()..color = const Color(0x55FFFFFF),
      );
  }
}

/// Wand ab der Bistro-Stufe: Holz, Lounge oder Marmor, mit Deko.
void _fancyWall(Canvas c, ShopLayout g, int level, _Lcg r) {
  final w = g.size.width, h = g.size.height;
  final wall = Rect.fromLTWH(0, 0, w, g.counter);
  final grill = g.skewerZone;
  switch (level) {
    case 3: // Bistro: warmer Putz, Holzvertäfelung unten
      c.drawRect(wall, Paint()..color = const Color(0xFFEBD9B4));
      final panelTop = g.counter - (g.counter - grill.top) * 0.45;
      c.drawRect(
        Rect.fromLTRB(0, panelTop, w, g.counter),
        Paint()..color = const Color(0xFF7A4B2A),
      );
      final plank = Paint()
        ..color = const Color(0xFF5E3820)
        ..strokeWidth = 2;
      for (var x = 0.0; x < w; x += 22) {
        c.drawLine(Offset(x, panelTop), Offset(x, g.counter), plank);
      }
      c.drawRect(
        Rect.fromLTWH(0, panelTop - 6, w, 6),
        Paint()..color = const Color(0xFF4A2C16),
      );
      _frames(c, g, const Color(0xFF6B4226), r);
    case 4: // Lounge: dunkles Petrol mit Streifen und Pendelleuchten
      c.drawRect(wall, Paint()..color = const Color(0xFF1F4E4A));
      final stripe = Paint()..color = const Color(0x14FFFFFF);
      for (var x = 0.0; x < w; x += 28) {
        c.drawRect(Rect.fromLTWH(x, 0, 10, g.counter), stripe);
      }
      c.drawRect(
        Rect.fromLTWH(0, g.counter - 40, w, 3),
        Paint()..color = const Color(0xFFD4AF37),
      );
      _frames(c, g, const Color(0xFFD4AF37), r);
      for (final fx in [0.12, 0.88]) {
        _pendant(c, Offset(w * fx, math.min(h * 0.32, grill.top + 40)));
      }
    default: // Döner-Palast: Marmor mit Gold und Kronleuchtern
      c.drawRect(wall, Paint()..color = const Color(0xFFF4F1EA));
      _veins(c, wall, r, const Color(0x40808080));
      final gold = Paint()..color = const Color(0xFFD4AF37);
      c.drawRect(Rect.fromLTWH(0, g.counter - 40, w, 3), gold);
      for (var x = 40.0; x < w; x += 120) {
        c.drawRect(Rect.fromLTWH(x, 0, 4, g.counter - 40), gold);
      }
      _frames(c, g, const Color(0xFFD4AF37), r);
      for (final fx in [0.12, 0.88]) {
        _chandelier(c, Offset(w * fx, math.min(h * 0.3, grill.top + 30)));
      }
  }
  // Weiches Licht hinter dem Grill
  c.drawRect(
    wall,
    Paint()
      ..shader = ui.Gradient.radial(Offset(g.cx, g.top), g.rt * 4, const [
        Color(0x33FFE0A0),
        Color(0x00FFE0A0),
      ]),
  );
}

/// Marmoradern.
void _veins(Canvas c, Rect a, _Lcg r, Color color) {
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..color = color;
  for (var i = 0; i < 9; i++) {
    var o = Offset(a.left + r.next() * a.width, a.top + r.next() * a.height);
    final path = Path()..moveTo(o.dx, o.dy);
    for (var k = 0; k < 5; k++) {
      final n = o + Offset(30 + r.next() * 50, (r.next() - .5) * 18);
      path.quadraticBezierTo(
        o.dx + 15 + r.next() * 20,
        o.dy + (r.next() - .5) * 14,
        n.dx,
        n.dy,
      );
      o = n;
    }
    c.save();
    c.clipRect(a);
    c.drawPath(path, p);
    c.restore();
  }
}

/// Zwei Bilderrahmen links und rechts vom Grill, wenn Platz ist.
void _frames(Canvas c, ShopLayout g, Color frame, _Lcg r) {
  final grill = g.skewerZone;
  final fw = math.min(90.0, grill.left - 40);
  if (fw < 40) return;
  final fh = fw * 0.75;
  final y = grill.top + (g.counter - grill.top) * 0.22;
  for (final x in [grill.left - 20 - fw, grill.right + 20]) {
    if (x + fw > g.size.width - 10) continue;
    final rect = Rect.fromLTWH(x, y, fw, fh);
    c.drawRect(rect.inflate(5), Paint()..color = frame);
    // Kleine Landschaft: Himmel, Hügel, Sonne
    c.drawRect(rect, Paint()..color = const Color(0xFF9CC9E8));
    c.drawPath(
      Path()
        ..moveTo(rect.left, rect.bottom - fh * 0.35)
        ..quadraticBezierTo(
          rect.center.dx,
          rect.bottom - fh * (0.6 + r.next() * 0.2),
          rect.right,
          rect.bottom - fh * 0.3,
        )
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(rect.left, rect.bottom)
        ..close(),
      Paint()..color = const Color(0xFF6FA548),
    );
    c.drawCircle(
      rect.topRight + Offset(-fw * 0.22, fh * 0.25),
      fh * 0.1,
      Paint()..color = const Color(0xFFFFE27A),
    );
  }
}

void _pendant(Canvas c, Offset o) {
  c.drawLine(
    Offset(o.dx, 0),
    o,
    Paint()
      ..color = const Color(0xFF111111)
      ..strokeWidth = 1.5,
  );
  c.drawCircle(
    o + const Offset(0, 14),
    46,
    Paint()
      ..shader = ui.Gradient.radial(o + const Offset(0, 14), 46, const [
        Color(0x55FFD98A),
        Color(0x00FFD98A),
      ]),
  );
  c.drawPath(
    Path()
      ..moveTo(o.dx - 16, o.dy + 14)
      ..lineTo(o.dx - 7, o.dy)
      ..lineTo(o.dx + 7, o.dy)
      ..lineTo(o.dx + 16, o.dy + 14)
      ..close(),
    Paint()..color = const Color(0xFFD4AF37),
  );
  c.drawCircle(
    o + const Offset(0, 15),
    5,
    Paint()..color = const Color(0xFFFFF3C4),
  );
}

void _chandelier(Canvas c, Offset o) {
  final gold = Paint()
    ..color = const Color(0xFFD4AF37)
    ..strokeWidth = 2
    ..style = PaintingStyle.stroke;
  c.drawLine(Offset(o.dx, 0), o, gold);
  c.drawCircle(
    o + const Offset(0, 12),
    60,
    Paint()
      ..shader = ui.Gradient.radial(o + const Offset(0, 12), 60, const [
        Color(0x66FFE9A8),
        Color(0x00FFE9A8),
      ]),
  );
  c.drawArc(
    Rect.fromCenter(center: o + const Offset(0, 6), width: 56, height: 22),
    0,
    math.pi,
    false,
    gold,
  );
  final candle = Paint()..color = const Color(0xFFFFF8E1);
  final flame = Paint()..color = const Color(0xFFFFC94D);
  for (var k = -2; k <= 2; k++) {
    final x = o.dx + k * 13.0;
    final y =
        o.dy + 6 + math.sqrt(math.max(0, 1 - (k / 2.15) * (k / 2.15))) * 11;
    c.drawRect(Rect.fromLTWH(x - 2, y - 10, 4, 10), candle);
    c.drawOval(
      Rect.fromCenter(center: Offset(x, y - 13), width: 4, height: 6),
      flame,
    );
  }
  for (var k = 0; k < 6; k++) {
    c.drawCircle(
      o + Offset(-20 + k * 8.0, 22 + (k.isEven ? 3 : 0)),
      2,
      Paint()..color = const Color(0xCCE0F4FF),
    );
  }
}

void _bottle(Canvas c, double x, double y, Color body, Color band) {
  final p = Paint()..color = body;
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(x - 12, y - 58, 24, 58),
      const Radius.circular(7),
    ),
    p,
  );
  c.drawPath(
    Path()
      ..moveTo(x - 6, y - 58)
      ..lineTo(x, y - 76)
      ..lineTo(x + 6, y - 58)
      ..close(),
    p,
  );
  c.drawRect(Rect.fromLTWH(x - 12, y - 24, 24, 6), Paint()..color = band);
  // Feine Kontur, damit helle Flaschen auch vor heller Wand sichtbar sind.
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(x - 12, y - 58, 24, 58),
      const Radius.circular(7),
    ),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x55000000),
  );
}

void _text(Canvas c, String s, Offset center, double size, Color color) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  tp.dispose();
}
