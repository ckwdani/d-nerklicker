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
/// (siehe Upgrade „Bessere Zutaten“).
ui.Picture buildShopBackground(ShopLayout g, {int ingredients = 0}) {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final w = g.size.width, h = g.size.height;
  final r = _Lcg(7);
  final p = Paint();

  // Fliesenwand
  c.drawRect(Rect.fromLTWH(0, 0, w, h), p..color = const Color(0xFFDDD5C3));
  final ts = math.max(34.0, math.min(w, h) / 12);
  for (var y = 0.0; y < g.counter; y += ts) {
    for (var x = 0.0; x < w; x += ts) {
      final v = (212 + r.next() * 14 - y / h * 30).round();
      p.color = Color.fromARGB(255, v, v - 6, v - 18);
      c.drawRect(Rect.fromLTWH(x + 1.5, y + 1.5, ts - 3, ts - 3), p);
    }
  }
  final grout = Paint()
    ..color = const Color(0xFF9C907A)
    ..strokeWidth = 2;
  for (var y = 0.0; y < g.counter; y += ts) {
    c.drawLine(Offset(0, y), Offset(w, y), grout);
  }
  for (var x = 0.0; x < w; x += ts) {
    c.drawLine(Offset(x, 0), Offset(x, g.counter), grout);
  }

  // Fett und Schmutz
  for (var i = 0; i < 38; i++) {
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
        const [Color.fromRGBO(70, 45, 20, .35), Color.fromRGBO(70, 45, 20, 0)],
        const [0.25, 1],
      ),
  );

  // Fettläufer
  final drip = Paint()..color = const Color.fromRGBO(110, 75, 30, .25);
  for (var i = 0; i < 14; i++) {
    final x = r.next() * w, y = r.next() * g.counter * 0.7;
    drip.strokeWidth = 1 + r.next() * 2.5;
    c.drawLine(
      Offset(x, y),
      Offset(x + (r.next() - .5) * 4, y + 20 + r.next() * 80),
      drip,
    );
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
        ..color = const Color(0xFF4A4040),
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
      final nameColor = i == 2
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
    p..color = const Color(0xFF8E2B22),
  );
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
        const [Color(0xFFD9DCDE), Color(0xFF9EA3A7), Color(0xFF5E6266)],
        const [0, .5, 1],
      ),
  );
  final scratch = Paint()
    ..color = const Color.fromRGBO(255, 255, 255, .25)
    ..strokeWidth = 1;
  for (var i = 0; i < 40; i++) {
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
