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

  /// Abtropfschale unter dem Spieß, in der sich die Späne sammeln.
  double get trayLeft => cx - rt * 1.1;
  double get trayRight => cx + rt * 1.1;
  double get trayY => counter - 26;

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

/// Ein abgeschnittener Fleischspan: gekräuselte, unregelmäßige Form.
class Shaving {
  Shaving({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.rot,
    required this.vr,
    required this.crust,
    required this.inner,
    required this.outline,
    required this.fiber,
    required this.strokeId,
    required this.cooked,
  });

  double x, y, vx, vy, rot, vr;

  /// Farbe der gebratenen Außenseite und der saftigeren Innenseite.
  final Color crust, inner;

  /// Umriss und Faserlinie in lokalen Koordinaten (Mitte = 0,0).
  final Path outline, fiber;

  /// Zu welchem Schnitt der Span gehört.
  final int strokeId;

  /// Only browned shavings are collected into a finished kebab.
  final bool cooked;

  bool landed = false;

  /// Zeit seit der Landung in der Schale.
  double restTime = 0;

  /// Lage, in die sich der Span nach der Landung sanft dreht.
  double restRot = 0;

  /// Ab diesem Zeitpunkt wird der Span zum Dürüm eingesammelt.
  double? collectAt;

  /// Startpunkt beim Einsammeln.
  Offset? collectFrom;

  /// Deckkraft und Größe (fürs Ausblenden und Einsammeln).
  double alpha = 1, scale = 1;
}

class FloatText {
  FloatText(this.text, this.x, this.y, this.color);
  final String text;
  final double x, y;
  final Color color;
  double t = 0;
}

/// Ein Dürüm: wartet, bis die Späne in der Schale liegen, wird daraus
/// gerollt und fliegt dann zum Zähler.
class Flyer {
  Flyer(this.x, this.y, this.startAt);
  final double x, y;

  /// Zeitpunkt, ab dem der Dürüm losfliegt.
  final double startAt;

  /// Fortschritt des Flugs (0..1).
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
  _Stroke(this.last, this.id);
  Offset last;
  final int id;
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
    shownDoener = doener;
    _buildGrid();
  }

  /// Aktuelle Spielwerte. Zum Ändern [applyConfig] nutzen.
  GameConfig config;
  final math.Random rng;
  final Set<String> owned;

  int doener;
  int total;

  /// Wert, den der Zähler gerade zeigt (springt erst hoch, wenn der Dürüm ankommt).
  int shownDoener = 0;

  static const eurosPerDoener = 3;
  int get euros => doener * eurosPerDoener;
  int get shownEuros => shownDoener * eurosPerDoener;

  /// Garzustand je Segment: 0 = roh, 1 = durch. Index: j * rows + k.
  late Float32List done;

  /// Leichtes Farbrauschen je Segment.
  late Float32List noise;

  double rot = 0;
  double time = 0;

  ShopLayout? layout;

  /// Ziel der Dürüm-Animation (Mitte des Zählers), wird vom Screen gesetzt.
  Offset? counterTarget;

  final List<Shaving> shavings = [];

  /// Position des Messers, solange geschnitten wird.
  Offset? knife;

  /// Höhe des Fleischhaufens in der Schale, je Abschnitt.
  final Float32List pile = Float32List(_pileBuckets);
  static const _pileBuckets = 14;

  int _strokeCount = 0;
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
    shavings.clear();
    pile.fillRange(0, pile.length, 0);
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

  // Wie lange ein Span in der Schale liegen bleibt, bevor er verblasst.
  static const restDuration = 2.5;
  static const fadeDuration = 0.5;

  // Ablauf eines gültigen Schnitts: Späne fallen und sammeln sich,
  // liegen kurz in der Schale, werden eingesammelt und als Dürüm gerollt,
  // dann fliegt er los.
  static const settleDelay = 0.6;
  static const collectDuration = 0.35;

  static const gravity = 1100.0;

  void _updateEffects(double dt) {
    final l = layout;
    for (var i = shavings.length - 1; i >= 0; i--) {
      final p = shavings[i];
      final collect = p.collectAt;
      if (collect != null && time >= collect && l != null) {
        // Einsammeln: zur Mitte der Schale ziehen und kleiner werden.
        p.collectFrom ??= Offset(p.x, p.y);
        final k = ((time - collect) / collectDuration).clamp(0.0, 1.0);
        final e = k * k;
        p.x = p.collectFrom!.dx + (l.cx - p.collectFrom!.dx) * e;
        p.y = p.collectFrom!.dy + (l.trayY - 8 - p.collectFrom!.dy) * e;
        p.scale = 1 - 0.8 * e;
        if (k >= 1) _removeShaving(i);
        continue;
      }
      if (!p.landed) {
        p.vy += gravity * dt;
        // Etwas Luftwiderstand, damit die Lappen weich fallen.
        final drag = math.pow(0.25, dt).toDouble();
        p.vx *= drag;
        p.vr *= math.pow(0.5, dt).toDouble();
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.rot += p.vr * dt;
        if (l != null) _tryLand(p, l);
      } else {
        // Liegt: Drehung beruhigt sich sanft, Span bleibt kurz liegen.
        p.restTime += dt;
        p.rot += (p.restRot - p.rot) * (1 - math.pow(0.0001, dt));
        if (p.collectAt == null && p.restTime > restDuration) {
          p.alpha = 1 - (p.restTime - restDuration) / fadeDuration;
          if (p.alpha <= 0) {
            _removeShaving(i);
            continue;
          }
        }
      }
      // Sicherheitsnetz, falls ein Span nie landet.
      if (p.y > (l?.size.height ?? 1e9) + 50) shavings.removeAt(i);
    }
    trail.removeWhere((p) => time - p.time > 0.16);
    for (var i = floats.length - 1; i >= 0; i--) {
      floats[i].t += dt;
      if (floats[i].t > 1) floats.removeAt(i);
    }
    for (var i = flyers.length - 1; i >= 0; i--) {
      if (time < flyers[i].startAt) continue;
      flyers[i].t += dt * 1.6;
      if (flyers[i].t >= 1) {
        flyers.removeAt(i);
        shownDoener = doener;
        onFlyerArrived?.call();
      }
    }
  }

  int _bucket(double x, ShopLayout l) =>
      ((x - l.trayLeft) / (l.trayRight - l.trayLeft) * _pileBuckets)
          .floor()
          .clamp(0, _pileBuckets - 1);

  void _tryLand(Shaving p, ShopLayout l) {
    final inTray = p.x > l.trayLeft && p.x < l.trayRight;
    final floor = inTray ? l.trayY - pile[_bucket(p.x, l)] : l.counter - 12;
    if (p.y < floor) return;
    if (inTray) {
      // Auf dem Haufen zur niedrigeren Seite abrutschen, damit er breit wird.
      var b = _bucket(p.x, l);
      final bw = (l.trayRight - l.trayLeft) / _pileBuckets;
      for (var step = 0; step < 3; step++) {
        final lo = b > 0 ? pile[b - 1] : double.infinity;
        final hi = b < _pileBuckets - 1 ? pile[b + 1] : double.infinity;
        final low = math.min(lo, hi);
        if (low >= pile[b] - 3) break;
        b = lo <= hi ? b - 1 : b + 1;
      }
      p.x = l.trayLeft + (b + 0.2 + rng.nextDouble() * 0.6) * bw;
      p.y = l.trayY - pile[b];
    }
    if (!inTray) p.y = floor;
    p.landed = true;
    p.vx = p.vy = p.vr = 0;
    // Flach hinlegen, aber nicht ganz gerade.
    final r = p.rot % tau;
    final flat = (r / math.pi).round() * math.pi;
    p.rot = r;
    p.restRot = flat + (rng.nextDouble() - 0.5) * 0.6;
    if (inTray) {
      final b = _bucket(p.x, l);
      pile[b] = math.min(22.0, pile[b] + 2.2);
      if (b > 0) pile[b - 1] = math.min(28.0, pile[b - 1] + 0.8);
      if (b < _pileBuckets - 1) {
        pile[b + 1] = math.min(28.0, pile[b + 1] + 0.8);
      }
    }
  }

  void _removeShaving(int i) {
    final p = shavings.removeAt(i);
    final l = layout;
    if (l == null || !p.landed) return;
    if (p.x > l.trayLeft && p.x < l.trayRight) {
      final b = _bucket(p.x, l);
      pile[b] = math.max(0.0, pile[b] - 2.2);
      if (b > 0) pile[b - 1] = math.max(0.0, pile[b - 1] - 0.8);
      if (b < _pileBuckets - 1) {
        pile[b + 1] = math.max(0.0, pile[b + 1] - 0.8);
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

  void startCut(Offset p, {bool showKnife = true}) {
    _stroke = _Stroke(p, ++_strokeCount);
    knife = showKnife ? p : null;
    trail
      ..clear()
      ..add(TrailPoint(p, time));
  }

  void moveCut(Offset p) {
    final s = _stroke;
    if (s == null) return;
    trail.add(TrailPoint(p, time));
    if (knife != null) knife = p;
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
    // Die Messerkante ist nicht gerade: je Zeile mal etwas breiter, mal schmaler.
    final reach = config.cutHalfWidth + 1;
    var brownSum = 0.0, rawSum = 0.0;
    var brownCount = 0, rawCount = 0;
    for (var o = -reach; o <= reach; o++) {
      final j = (h.j + o) % cols;
      final id = j * rows + h.k;
      if (s.cells.containsKey(id)) continue;
      final edge = o.abs() > config.cutHalfWidth;
      // Außen nur angeschnitten, und das nicht in jeder Zeile.
      if (edge && rng.nextDouble() < 0.45) continue;
      final d = done[id];
      s.cells[id] = d;
      s.rows.add(h.k);
      done[id] = edge ? d * (0.35 + rng.nextDouble() * 0.35) : 0;
      if (d >= config.minDone) {
        brownSum += d;
        brownCount++;
      } else {
        rawSum += d;
        rawCount++;
      }
    }
    if (brownCount + rawCount == 0) return;
    // Etwa jede zweite Zeile gibt einen Span, er löst sich genau am Messer.
    if (rng.nextDouble() < 0.6) {
      if (brownCount > 0) {
        _spawnShaving(p, brownSum / brownCount, math.min(brownCount, 4), s.id);
      }
      if (rawCount > 0) {
        _spawnShaving(p, rawSum / rawCount, math.min(rawCount, 4), s.id);
      }
    }
  }

  void _spawnShaving(Offset p, double cooked, int width, int strokeId) {
    // Breite, dünne Fleischlappen mit ausgefransten Rändern.
    final len = 14.0 + width * 2.5 + rng.nextDouble() * 8;
    final thick = 6.0 + rng.nextDouble() * 4;
    final curl = (rng.nextDouble() - 0.5) * 0.6;
    final top = <Offset>[], bottom = <Offset>[];
    final fiber = Path();
    const segs = 7;
    for (var i = 0; i <= segs; i++) {
      final t = i / segs;
      final x = (t - 0.5) * len;
      final y = curl * math.sin(t * math.pi) * len * 0.3;
      // Enden rundlich, Ränder unregelmäßig.
      final hw = thick / 2 * (0.35 + 0.65 * math.sqrt(math.sin(t * math.pi)));
      top.add(Offset(x, y - hw * (0.75 + rng.nextDouble() * 0.5)));
      bottom.add(Offset(x, y + hw * (0.75 + rng.nextDouble() * 0.5)));
      final fy = y + (rng.nextDouble() - 0.5) * thick * 0.25;
      if (i == 0) {
        fiber.moveTo(x * 0.8, fy);
      } else {
        fiber.lineTo(x * 0.8, fy);
      }
    }
    final outline = Path()..moveTo(top.first.dx, top.first.dy);
    for (final o in top.skip(1)) {
      outline.lineTo(o.dx, o.dy);
    }
    for (final o in bottom.reversed) {
      outline.lineTo(o.dx, o.dy);
    }
    outline.close();
    shavings.add(
      Shaving(
        x: p.dx,
        y: p.dy,
        // Fällt vom Spieß weg nach vorn unten, kaum zur Seite.
        vx: (rng.nextDouble() - 0.5) * 30,
        vy: 10 + rng.nextDouble() * 30,
        rot: (rng.nextDouble() - 0.5) * 0.8,
        vr: (rng.nextDouble() - 0.5) * 5,
        crust: meatColor(cooked, -0.6, 0.92),
        inner: meatColor(cooked * 0.55, 0.4, 1.05),
        outline: outline,
        fiber: fiber,
        strokeId: strokeId,
        cooked: cooked >= config.minDone,
      ),
    );
  }

  CutResult endCut() {
    final s = _stroke;
    _stroke = null;
    knife = null;
    if (s == null || s.cells.isEmpty) return CutResult.missed;
    // Raw cells contribute no meat, even when browned cells lift the average.
    final brownCells = s.cells.values.where((d) => d >= config.minDone).length;
    final brownPortion = brownCells / (rows * (config.cutHalfWidth * 2 + 1));
    final frac = s.rows.length / rows;
    final x = s.last.dx, y = s.last.dy;
    if (frac < config.minCutFrac) {
      floats.add(FloatText('Länger ziehen!', x, y, const Color(0xFFFFF1C9)));
      return CutResult.tooShort;
    }
    if (brownPortion < config.minCutFrac) {
      floats.add(FloatText('Zu roh!', x, y, const Color(0xFFFF9A8A)));
      return CutResult.tooRaw;
    }
    doener += config.yieldPerCut;
    total += config.yieldPerCut;
    // Die Späne sammeln sich erst kurz in der Schale, dann wird gerollt.
    final l = layout;
    var fall = 0.0;
    for (final sh in shavings) {
      if (sh.strokeId == s.id && sh.cooked && !sh.landed && l != null) {
        // Wie lange braucht der Span noch bis in die Schale?
        final dy = math.max(0.0, l.trayY - sh.y);
        final t =
            (-sh.vy + math.sqrt(sh.vy * sh.vy + 2 * gravity * dy)) / gravity;
        fall = math.max(fall, t);
      }
    }
    final collectAt = time + fall + settleDelay;
    for (final sh in shavings) {
      if (sh.strokeId == s.id && sh.cooked) sh.collectAt = collectAt;
    }
    final fx = l?.cx ?? x, fy = (l?.trayY ?? y) - 14;
    flyers.add(Flyer(fx, fy, collectAt + collectDuration));
    floats.add(
      FloatText(
        '+${config.yieldPerCut * eurosPerDoener} €',
        fx + 40,
        fy - 20,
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

/// Wie [meatColor], aber direkt als ARGB-Zahl (schneller fürs Dreiecksnetz).
int meatArgb(double d, double n, double light) {
  final f = light * (1 + 0.07 * n);
  final r = ((214 + (160 - 214) * d) * f).clamp(0, 255).toInt();
  final g = ((128 + (92 - 128) * d) * f).clamp(0, 255).toInt();
  final b = ((124 + (44 - 124) * d) * f).clamp(0, 255).toInt();
  return (0xFF << 24 | r << 16 | g << 8 | b).toSigned(32);
}

/// Rohes Rosa bis Goldbraun, mit Licht und Rauschen.
Color meatColor(double d, double n, double light) {
  const r0 = [214.0, 128.0, 124.0], r1 = [160.0, 92.0, 44.0];
  final f = light * (1 + 0.07 * n);
  int ch(int i) => ((r0[i] + (r1[i] - r0[i]) * d) * f).clamp(0, 255).toInt();
  return Color.fromARGB(255, ch(0), ch(1), ch(2));
}
