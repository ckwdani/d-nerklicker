import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'config.dart';

const double tau = math.pi * 2;

/// Winkel auf (-pi, pi] bringen.
double wrapAngle(double a) {
  a %= tau;
  if (a > math.pi) a -= tau;
  return a;
}

/// Lage von Spieß, Grill und Theke für eine Bildschirmgröße.
class ShopLayout {
  ShopLayout._(
    this.size,
    this.cx,
    this.top,
    this.bot,
    this.rt,
    this.rb,
    this.t,
    this.counter,
  );

  factory ShopLayout.fromSize(Size s) {
    final rt = math.min(s.width * 0.22, s.height * 0.17);
    return ShopLayout._(
      s,
      s.width / 2,
      s.height * 0.24,
      s.height * 0.72,
      rt,
      rt * 0.58,
      0.16,
      s.height * 0.79,
    );
  }

  final Size size;

  /// Mitte des Spießes (x).
  final double cx;

  /// Ober- und Unterkante des Fleisches.
  final double top, bot;

  /// Radius oben und unten (der Spieß verjüngt sich).
  final double rt, rb;

  /// Neigung: Verhältnis Ellipsenhöhe zu Radius.
  final double t;

  /// Oberkante der Theke.
  final double counter;

  /// Grey grill housing and its skewer interaction zone.
  Rect get skewerZone => Rect.fromLTWH(
    cx - rt * 1.35,
    top - rt * 0.5,
    rt * 2.7,
    (bot - top) + rt * 0.9,
  );

  double rowY(int k, int rows) => top + (bot - top) * k / rows;
  double radiusAt(double y) => rt + (rb - rt) * (y - top) / (bot - top);
}

class Particle {
  Particle(this.x, this.y, this.vx, this.vy, this.rot, this.vr, this.color);
  double x, y, vx, vy, rot, vr;
  final Color color;
  double life = 2.2;
  bool landed = false;
}

class FloatText {
  FloatText(this.text, this.x, this.y, this.color);
  final String text;
  final double x, y;
  final Color color;
  double t = 0;
}

class Flyer {
  Flyer(this.x, this.y);
  final double x, y;
  double t = 0;
}

class TrailPoint {
  TrailPoint(this.p, this.time);
  final Offset p;
  final double time;
}

class CellHit {
  const CellHit(this.j, this.k);
  final int j, k;
}

enum CutResult { scored, tooShort, tooRaw, missed }

class _Stroke {
  _Stroke(this.last);
  Offset last;
  final Map<int, double> cells = {};
  final Set<int> rows = {};
}

/// Komplette Spiellogik, ohne Flutter-Widgets, damit sie testbar bleibt.
class GameState {
  GameState({
    this.config = baseConfig,
    math.Random? random,
    this.doener = 0,
    this.total = 0,
    Set<String>? owned,
  }) : rng = random ?? math.Random(),
       owned = owned ?? {} {
    _buildGrid();
  }

  /// Aktuelle Spielwerte. Zum Ändern [applyConfig] nutzen.
  GameConfig config;
  final math.Random rng;
  final Set<String> owned;

  int doener;
  int total;

  /// Wert, den der Zähler gerade zeigt (springt erst hoch, wenn der Dürüm ankommt).
  late int shownDoener = doener;

  /// Garzustand je Segment: 0 = roh, 1 = durch. Index: j * rows + k.
  late Float32List done;

  /// Leichtes Farbrauschen je Segment.
  late Float32List noise;

  double rot = 0;
  double time = 0;

  ShopLayout? layout;

  /// Ziel der Dürüm-Animation (Mitte des Zählers), wird vom Screen gesetzt.
  Offset? counterTarget;

  final List<Particle> particles = [];
  final List<FloatText> floats = [];
  final List<Flyer> flyers = [];
  final List<TrailPoint> trail = [];

  /// Abdunkeln durch die flackernde Neonröhre (Restdauer in s).
  double flicker = 0;

  /// Wird nach jedem gültigen Schnitt aufgerufen (zum Speichern).
  void Function()? onScored;

  /// Wird aufgerufen, wenn ein Dürüm am Zähler ankommt.
  void Function()? onFlyerArrived;

  _Stroke? _stroke;

  int get cols => config.cols;
  int get rows => config.rows;

  void _buildGrid() {
    final n = cols * rows;
    done = Float32List(n)..fillRange(0, n, 1);
    final rowNoise = List.generate(rows, (_) => rng.nextDouble() * 2 - 1);
    noise = Float32List(n);
    for (var id = 0; id < n; id++) {
      noise[id] =
          rowNoise[id % rows] * 0.75 + (rng.nextDouble() * 2 - 1) * 0.25;
    }
  }

  /// Neue Werte übernehmen (z. B. nach einem Upgrade-Kauf).
  void applyConfig(GameConfig c) {
    final rebuild = c.cols != config.cols || c.rows != config.rows;
    config = c;
    if (rebuild) _buildGrid();
  }

  void reset() {
    doener = 0;
    total = 0;
    shownDoener = 0;
    done.fillRange(0, done.length, 1);
    flyers.clear();
  }

  // ---------- Zeit ----------

  void update(double dt, {bool reduceMotion = false}) {
    time += dt;
    rot = (rot + config.rotSpeed * dt) % tau;
    cook(dt);
    _updateEffects(dt);
    if (!reduceMotion) {
      if (flicker > 0) {
        flicker -= dt;
      } else if (rng.nextDouble() < 0.004) {
        flicker = 0.12;
      }
    } else {
      flicker = 0;
    }
  }

  /// Der Grill sitzt hinter dem Spieß: Segmente auf der Rückseite garen.
  void cook(double dt) {
    final step = tau / cols;
    for (var j = 0; j < cols; j++) {
      final heat = math.max(
        0.0,
        -math.cos(wrapAngle(j * step + step / 2 + rot)),
      );
      final inc = config.cookRate * heat * heat * 1.6 * dt;
      if (inc <= 0) continue;
      for (var k = 0; k < rows; k++) {
        final id = j * rows + k;
        if (done[id] < 1) done[id] = math.min(1.0, done[id] + inc);
      }
    }
  }

  void _updateEffects(double dt) {
    final l = layout;
    for (var i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      if (!p.landed) {
        p.vy += 500 * dt;
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.rot += p.vr * dt;
        if (l != null && p.y > l.counter - 27) {
          p.y = l.counter - 27;
          p.landed = true;
        }
      }
      p.life -= dt;
      if (p.life <= 0) particles.removeAt(i);
    }
    trail.removeWhere((p) => time - p.time > 0.16);
    for (var i = floats.length - 1; i >= 0; i--) {
      floats[i].t += dt;
      if (floats[i].t > 1) floats.removeAt(i);
    }
    for (var i = flyers.length - 1; i >= 0; i--) {
      flyers[i].t += dt * 1.6;
      if (flyers[i].t >= 1) {
        flyers.removeAt(i);
        shownDoener = doener;
        onFlyerArrived?.call();
      }
    }
  }

  // ---------- Schneiden ----------

  /// Welches Segment liegt unter diesem Bildschirmpunkt?
  CellHit? hit(Offset pt) {
    final l = layout;
    if (l == null) return null;
    final x = pt.dx, y = pt.dy;
    if (y < l.top || y > l.bot + l.rb * l.t) return null;
    final h = l.bot - l.top;
    var k = ((y - l.top) / h * rows).floor().clamp(0, rows - 1);
    final r = l.radiusAt(l.rowY(k, rows) + 1);
    final dx = x - l.cx;
    if (dx.abs() > r * 0.98) return null;
    final ph = math.asin(dx / r);
    final yb = y - r * l.t * math.cos(ph);
    k = ((yb - l.top) / h * rows).floor().clamp(0, rows - 1);
    final j = (((ph - rot) % tau) / (tau / cols)).floor() % cols;
    return CellHit(j, k);
  }

  void startCut(Offset p) {
    _stroke = _Stroke(p);
    trail
      ..clear()
      ..add(TrailPoint(p, time));
  }

  void moveCut(Offset p) {
    final s = _stroke;
    if (s == null) return;
    trail.add(TrailPoint(p, time));
    // Nur die Abwärtsbewegung schneidet.
    if (p.dy > s.last.dy) {
      final steps = ((p.dy - s.last.dy) / 3).ceil();
      for (var i = 1; i <= steps; i++) {
        _cutAt(Offset.lerp(s.last, p, i / steps)!, s);
      }
    }
    s.last = p;
  }

  void _cutAt(Offset p, _Stroke s) {
    final h = hit(p);
    if (h == null) return;
    for (var o = -config.cutHalfWidth; o <= config.cutHalfWidth; o++) {
      final j = (h.j + o) % cols;
      final id = j * rows + h.k;
      if (s.cells.containsKey(id)) continue;
      final d = done[id];
      s.cells[id] = d;
      s.rows.add(h.k);
      done[id] = 0;
      if (o == 0 || rng.nextBool()) {
        particles.add(
          Particle(
            p.dx + o * 4,
            p.dy,
            (rng.nextDouble() - 0.5) * 60,
            -20 - rng.nextDouble() * 40,
            rng.nextDouble() * 3,
            (rng.nextDouble() - 0.5) * 8,
            meatColor(d, 0, 1),
          ),
        );
      }
    }
  }

  CutResult endCut() {
    final s = _stroke;
    _stroke = null;
    if (s == null || s.cells.isEmpty) return CutResult.missed;
    final avg = s.cells.values.reduce((a, b) => a + b) / s.cells.length;
    final frac = s.rows.length / rows;
    final x = s.last.dx, y = s.last.dy;
    if (frac < config.minCutFrac) {
      floats.add(FloatText('Länger ziehen!', x, y, const Color(0xFFFFF1C9)));
      return CutResult.tooShort;
    }
    if (avg < config.minDone) {
      floats.add(FloatText('Zu roh!', x, y, const Color(0xFFFF9A8A)));
      return CutResult.tooRaw;
    }
    doener += config.yieldPerCut;
    total += config.yieldPerCut;
    flyers.add(Flyer(x, y));
    floats.add(
      FloatText(
        '+${config.yieldPerCut}',
        x + 30,
        y - 10,
        const Color(0xFFFFD38A),
      ),
    );
    onScored?.call();
    return CutResult.scored;
  }

  // ---------- Fliege ----------

  /// Eine Fliege, weil die Bude halt so ist.
  Offset flyPosition() {
    final s = layout?.size ?? Size.zero;
    final t = time + 37;
    return Offset(
      s.width * 0.5 +
          math.sin(t * 0.7) * s.width * 0.38 +
          math.sin(t * 3.3) * 30,
      s.height * 0.42 +
          math.sin(t * 1.1) * s.height * 0.18 +
          math.cos(t * 4.1) * 20,
    );
  }
}

/// Rohes Rosa bis Goldbraun, mit Licht und Rauschen.
Color meatColor(double d, double n, double light) {
  const r0 = [214.0, 128.0, 124.0], r1 = [160.0, 92.0, 44.0];
  final f = light * (1 + 0.07 * n);
  int ch(int i) => ((r0[i] + (r1[i] - r0[i]) * d) * f).clamp(0, 255).toInt();
  return Color.fromARGB(255, ch(0), ch(1), ch(2));
}
