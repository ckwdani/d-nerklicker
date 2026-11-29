import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../strings/farm.dart';
import 'comic.dart';

/// Farben des Farmhauses je Optikstufe.
class _HouseStyle {
  const _HouseStyle({
    required this.wall,
    required this.roof,
    required this.trim,
    required this.shutter,
    required this.door,
    required this.post,
    this.shutters = true,
    this.flowers = true,
    this.stack = false,
  });

  final Color wall, roof, trim, shutter, door, post;
  final bool shutters, flowers, stack;
}

const _styles = [
  // Bauernhof: Creme, rotes Dach, grüne Läden
  _HouseStyle(
    wall: Color(0xFFF6E6C6),
    roof: Color(0xFFC8432F),
    trim: Color(0xFFFFFBF2),
    shutter: Color(0xFF2F8150),
    door: Color(0xFF8A4326),
    post: Color(0xFFFFFBF2),
  ),
  // Hof mit Stallungen: gelb, blaue Läden
  _HouseStyle(
    wall: Color(0xFFF5D47C),
    roof: Color(0xFFB53A2B),
    trim: Color(0xFFFFFBF2),
    shutter: Color(0xFF2F6E9E),
    door: Color(0xFF2F6E9E),
    post: Color(0xFFFFFBF2),
  ),
  // Großstall: helles Blau, Blechdach
  _HouseStyle(
    wall: Color(0xFFDCE7EC),
    roof: Color(0xFF5C7A8A),
    trim: Color(0xFFFFFFFF),
    shutter: Color(0xFFC8432F),
    door: Color(0xFFC8432F),
    post: Color(0xFFFFFFFF),
  ),
  // Mastbetrieb: Beton, keine Läden mehr
  _HouseStyle(
    wall: Color(0xFFC8CBC6),
    roof: Color(0xFF4A5257),
    trim: Color(0xFFE6E8E4),
    shutter: Color(0xFF6E777C),
    door: Color(0xFF6E777C),
    post: Color(0xFF9AA2A6),
    shutters: false,
    flowers: false,
  ),
  // Fleischfabrik: dunkler Beton, Schornstein
  _HouseStyle(
    wall: Color(0xFFA9AEAA),
    roof: Color(0xFF353B3E),
    trim: Color(0xFFCDD1CD),
    shutter: Color(0xFF55606A),
    door: Color(0xFF3F4648),
    post: Color(0xFF7E878B),
    shutters: false,
    flowers: false,
    stack: true,
  ),
];

/// Das Farmhaus von vorn, so groß wie möglich in [box], unten bündig und
/// mittig. Gezeichnet in einem Raster von 100 × 64 Einheiten; alle Punkte
/// landen auf ganzen Pixeln. [k] ist die Konturbreite in Pixeln.
void paintFarmHouse(Canvas c, Rect box, int stage, double time, double k) {
  final st = _styles[stage.clamp(0, _styles.length - 1)];
  final s = math.min(box.width / 100, box.height / 64);
  final ox = box.center.dx - 50 * s, oy = box.bottom - 64 * s;
  double x(double u) => (ox + u * s).roundToDouble();
  double y(double v) => (oy + v * s).roundToDouble();
  Offset p(double u, double v) => Offset(x(u), y(v));
  Rect r(double l, double t, double rr, double b) =>
      Rect.fromLTRB(x(l), y(t), x(rr), y(b));
  final fine = math.max(1.0, k / 2);
  Paint line(Color col) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = fine
    ..color = col;

  // ---- Schatten und Büsche ----
  groundShadow(c, r(10, 60, 90, 66));
  for (final (cx, sz) in [(9.0, 1.0), (91.0, 1.0), (15.5, 0.7), (84.5, 0.7)]) {
    _bush(c, p(cx, 64 - 5.5 * sz), 7 * sz * s, k, stage);
  }

  // ---- Schornstein (hinter dem Dach) ----
  if (st.stack) {
    final stack = r(67, -2, 74, 22);
    comicRect(c, stack, const Color(0xFFB0563E), k);
    for (final v in [2.0, 6.0]) {
      c.drawRect(
        Rect.fromLTRB(stack.left + k / 2, y(v), stack.right - k / 2, y(v + 2)),
        Paint()..color = const Color(0xFFF2ECDD),
      );
    }
    _smoke(c, Offset(stack.center.dx, stack.top), s, k, time, dark: true);
  } else {
    final chimney = r(66, 8, 72, 22);
    comicRect(c, chimney, const Color(0xFFA9533B), k);
    for (var v = 11.0; v < 22; v += 3) {
      c.drawLine(
        Offset(chimney.left + k / 2, y(v) + 0.5),
        Offset(chimney.right - k / 2, y(v) + 0.5),
        line(const Color(0x66000000)),
      );
    }
    comicRect(c, r(65, 6.5, 73, 9), const Color(0xFF7B3A2A), k);
    _smoke(c, p(69, 6), s, k, time, dark: false);
  }

  // ---- Dach (Ortgang um den Giebel) ----
  const apexX = 50.0, apexY = 8.0, eave = 31.0, wl = 20.0, wr = 80.0;
  const band = 4.2; // Breite des Dachrands in Einheiten
  final slope = (eave - apexY) / (apexX - wl);
  final lift = band * math.sqrt(1 + slope * slope);
  final outerApex = apexY - lift;
  const outerEave = eave;
  final reach = (outerEave - outerApex) / slope;
  final roof = Path()
    ..moveTo(x(apexX - reach), y(outerEave))
    ..lineTo(x(apexX), y(outerApex))
    ..lineTo(x(apexX + reach), y(outerEave))
    ..lineTo(x(wr), y(outerEave))
    ..lineTo(x(apexX), y(apexY))
    ..lineTo(x(wl), y(outerEave))
    ..close();
  comicPath(c, roof, st.roof, k);
  // Ziegelkante: helle Linie parallel zur Traufe
  final ridge = inkPaint(fine, lighter(st.roof, 0.35));
  final inset = lift * 0.35;
  c.drawLine(
    Offset(x(apexX - reach + inset / slope + 1.5), y(outerEave - 1.2)),
    Offset(x(apexX), y(outerApex + inset)),
    ridge,
  );
  c.drawLine(
    Offset(x(apexX), y(outerApex + inset)),
    Offset(x(apexX + reach - inset / slope - 1.5), y(outerEave - 1.2)),
    ridge,
  );

  // ---- Wand mit Giebel ----
  final wall = Path()
    ..moveTo(x(wl), y(60))
    ..lineTo(x(wl), y(eave))
    ..lineTo(x(apexX), y(apexY))
    ..lineTo(x(wr), y(eave))
    ..lineTo(x(wr), y(60))
    ..close();
  c.drawPath(wall, Paint()..color = st.wall);
  // Stülpschalung: gleichmäßige waagerechte Fugen
  c.save();
  c.clipPath(wall);
  final siding = line(darker(st.wall, 0.16));
  for (var v = apexY + 3; v < 60; v += 3) {
    c.drawLine(Offset(x(wl), y(v) + 0.5), Offset(x(wr), y(v) + 0.5), siding);
  }
  // Schatten unter dem Dachrand
  c.drawPath(
    Path()
      ..moveTo(x(wl), y(eave))
      ..lineTo(x(apexX), y(apexY))
      ..lineTo(x(wr), y(eave))
      ..lineTo(x(wr), y(eave + 2))
      ..lineTo(x(apexX), y(apexY + 2.4))
      ..lineTo(x(wl), y(eave + 2))
      ..close(),
    Paint()..color = const Color(0x22000000),
  );
  c.restore();
  // Eckbretter
  for (final u in [wl, wr - 2]) {
    c.drawRect(r(u, eave, u + 2, 60), Paint()..color = st.trim);
  }
  c.drawPath(wall, inkPaint(k));

  // Rundfenster im Giebel
  _roundWindow(c, p(apexX, 20.5), 3.6 * s, k, st);

  // ---- Obere Fenster und Schild ----
  for (final u in [25.0, 66.0]) {
    _window(c, r(u, 34, u + 9, 43), k, fine, st);
  }
  final sign = r(39.5, 35, 60.5, 42);
  comicRect(c, sign, const Color(0xFF3B2A20), k, radius: 2);
  // Schriftgröße so wählen, dass der Name ganz aufs Schild passt.
  var fontSize = (sign.height * 0.58).roundToDouble();
  late TextPainter label;
  do {
    label = TextPainter(
      text: TextSpan(
        text: FarmText.houseSign(stage),
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.3,
          color: const Color(0xFFFFD34D),
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    fontSize -= 0.5;
  } while (label.width > sign.width - 3 * k && fontSize > 5);
  label.paint(
    c,
    Offset(
      (sign.center.dx - label.width / 2).roundToDouble(),
      (sign.center.dy - label.height / 2).roundToDouble(),
    ),
  );

  // ---- Veranda ----
  final porchBack = r(wl, 48, wr, 60);
  c.drawRect(porchBack, Paint()..color = const Color(0x26000000));
  // Erdgeschoss: Tür und Fenster im Schatten der Veranda
  final door = r(45, 49.5, 55, 60);
  comicRect(c, door, st.door, k);
  comicRect(c, r(47, 51, 53, 54.5), const Color(0xFFBFE4F4), fine);
  c.drawCircle(p(53.4, 56), math.max(1.2, 0.5 * s), Paint()..color = ink);
  for (final u in [26.0, 66.0]) {
    _window(c, r(u, 50.5, u + 8, 57), k, fine, st, shutters: false);
  }
  // Boden der Veranda
  comicRect(c, r(wl - 2, 59, wr + 2, 61), darker(st.post, 0.18), k);
  // Pfosten, gleichmäßig verteilt
  const posts = [21.0, 35.0, 63.0, 77.0];
  for (final u in posts) {
    comicRect(c, r(u, 47.5, u + 2, 59), st.post, k);
  }
  // Geländer zwischen den Pfosten, nicht vor der Tür
  for (final (a, b) in [(23.0, 35.0), (65.0, 77.0)]) {
    comicRect(c, r(a, 53, b, 54.2), st.post, fine);
    for (var u = a + 2; u < b - 0.5; u += 2) {
      c.drawLine(
        Offset(x(u) + 0.5, y(54.2)),
        Offset(x(u) + 0.5, y(59)),
        inkPaint(fine),
      );
    }
  }
  // Verandadach
  final porchRoof = Path()
    ..moveTo(x(wl - 3), y(48))
    ..lineTo(x(wl - 1), y(44.5))
    ..lineTo(x(wr + 1), y(44.5))
    ..lineTo(x(wr + 3), y(48))
    ..close();
  comicPath(c, porchRoof, st.roof, k);
  c.drawLine(
    Offset(x(wl), y(45.6) + 0.5),
    Offset(x(wr), y(45.6) + 0.5),
    inkPaint(fine, lighter(st.roof, 0.35)),
  );

  // ---- Sockel und Treppe ----
  final base = r(wl - 2, 61, wr + 2, 64);
  comicRect(c, base, const Color(0xFF9C9488), k);
  for (var u = wl + 4; u < wr; u += 6) {
    c.drawLine(
      Offset(x(u) + 0.5, base.top + k / 2),
      Offset(x(u) + 0.5, base.bottom - k / 2),
      line(const Color(0x55000000)),
    );
  }
  comicRect(c, r(43, 61, 57, 62.6), const Color(0xFFBDB5A8), k);
  comicRect(c, r(41.5, 62.6, 58.5, 64), const Color(0xFFBDB5A8), k);
}

void _window(
  Canvas c,
  Rect w,
  double k,
  double fine,
  _HouseStyle st, {
  bool shutters = true,
}) {
  if (shutters && st.shutters) {
    final sw = (w.width * 0.32).roundToDouble();
    for (final l in [w.left - sw - k, w.right + k]) {
      final sh = Rect.fromLTWH(l, w.top, sw, w.height);
      comicRect(c, sh, st.shutter, k);
      final slat = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = fine
        ..color = darker(st.shutter, 0.3);
      for (var t = 1; t < 4; t++) {
        final yy = (sh.top + sh.height * t / 4).roundToDouble() + 0.5;
        c.drawLine(Offset(sh.left + k, yy), Offset(sh.right - k, yy), slat);
      }
    }
  }
  comicRect(c, w, st.trim, k);
  final glass = w.deflate(k + fine);
  c.drawRect(glass, Paint()..color = const Color(0xFF8ECFEA));
  c.save();
  c.clipRect(glass);
  c.drawPath(
    Path()
      ..moveTo(glass.left, glass.bottom - glass.height * 0.35)
      ..lineTo(glass.left + glass.width * 0.55, glass.top)
      ..lineTo(glass.left + glass.width * 0.8, glass.top)
      ..lineTo(glass.left, glass.bottom)
      ..close(),
    Paint()..color = const Color(0x66FFFFFF),
  );
  c.restore();
  // Sprossenkreuz
  final bar = Paint()..color = st.trim;
  final cx = glass.center.dx.roundToDouble(),
      cy = glass.center.dy.roundToDouble();
  c.drawRect(Rect.fromLTRB(cx - fine, glass.top, cx + fine, glass.bottom), bar);
  c.drawRect(Rect.fromLTRB(glass.left, cy - fine, glass.right, cy + fine), bar);
  c.drawRect(w.deflate(k / 2), inkPaint(k));
  if (shutters && st.flowers) {
    final box = Rect.fromLTRB(
      w.left - k,
      w.bottom,
      w.right + k,
      (w.bottom + w.height * 0.22).roundToDouble(),
    );
    const petals = [Color(0xFFFF6F91), Color(0xFFFFD34D), Color(0xFFFFFFFF)];
    final n = 4;
    for (var i = 0; i < n; i++) {
      final fx = box.left + box.width * (i + 0.5) / n;
      c.drawCircle(
        Offset(fx, box.top - 1),
        box.height * 0.55,
        Paint()..color = const Color(0xFF3E9A4A),
      );
      comicCircle(
        c,
        Offset(fx, box.top - box.height * 0.6),
        box.height * 0.42,
        petals[i % 3],
        1,
      );
    }
    comicRect(c, box, const Color(0xFF8A5532), k);
  }
}

void _roundWindow(Canvas c, Offset o, double r, double k, _HouseStyle st) {
  comicCircle(c, o, r, st.trim, k);
  comicCircle(c, o, r - k * 1.6, const Color(0xFF8ECFEA), k * 0.5);
  final bar = Paint()..color = st.trim;
  c.drawRect(Rect.fromCenter(center: o, width: k, height: r * 1.6), bar);
  c.drawRect(Rect.fromCenter(center: o, width: r * 1.6, height: k), bar);
}

void _bush(Canvas c, Offset o, double r, double k, int stage) {
  final fill = stage >= 3 ? const Color(0xFF6F8A5A) : const Color(0xFF3E9A4A);
  final p = Path()
    ..addOval(
      Rect.fromCircle(center: o + Offset(-r * 0.55, r * 0.2), radius: r * 0.7),
    )
    ..addOval(
      Rect.fromCircle(center: o + Offset(r * 0.55, r * 0.2), radius: r * 0.7),
    )
    ..addOval(
      Rect.fromCircle(center: o + Offset(0, -r * 0.2), radius: r * 0.8),
    );
  final merged = Path.combine(PathOperation.union, p, Path());
  comicPath(c, merged, fill, k);
  c.drawArc(
    Rect.fromCircle(center: o + Offset(-r * 0.15, -r * 0.3), radius: r * 0.5),
    math.pi * 1.1,
    math.pi * 0.5,
    false,
    inkPaint(k, const Color(0x55FFFFFF)),
  );
}

void _smoke(
  Canvas c,
  Offset top,
  double s,
  double k,
  double time, {
  required bool dark,
}) {
  for (var i = 0; i < 3; i++) {
    final t = (time * 0.25 + i / 3) % 1;
    final o = top + Offset(t * 5 * s + math.sin(t * 5 + i) * s, -t * 7 * s);
    final a = (1 - t) * (dark ? 0.75 : 0.85);
    comicCircle(
      c,
      o,
      (1.4 + t * 1.8) * s,
      dark
          ? Color.fromRGBO(110, 108, 104, a)
          : Color.fromRGBO(255, 255, 255, a),
      k * 0.6 * (1 - t),
    );
  }
}
