/// Die Tierherde auf der Farm: Tiere wuseln im Gehege herum, ziehen sich
/// gegenseitig an, stoßen zusammen und verlieben sich. Dann steigen Herzen
/// auf und es kommen mehrere Jungtiere zur Welt, solange die Behausungen
/// Platz haben. Nach einiger Zeit auf der Farm läuft jedes Tier selbst zur
/// Tür des Döner-Tors links am Gehege.
///
/// Reine Spiellogik ohne Flutter, damit sie sich testen lässt. Gezeichnet
/// wird sie von `herd_view.dart`.
///
/// Koordinaten zählen in Gehegehöhen: y läuft von 0 (oben) bis 1 (unten),
/// x von 0 (linker Zaun mit der Tor-Tür) bis [Herd.aspect] (Breite durch
/// Höhe des Geheges).
library;

import 'dart:math' as math;

import '../config/herd_config.dart';

class Animal {
  Animal({
    required this.id,
    required this.x,
    required this.y,
    required this.heading,
    this.age = 0,
  });

  final int id;
  double x, y;

  /// Laufrichtung in rad, 0 = nach rechts.
  double heading;

  /// Alter in Sekunden seit der Geburt.
  double age;

  double turnTimer = 0;

  /// > 0: steht und grast.
  double idle = 0;

  /// > 0: steht verliebt da, bis der Nachwuchs kommt.
  double inLove = 0;

  /// > 0: braucht nach Nachwuchs noch Pause.
  double loveCooldown = 0;

  /// Läuft gerade zur Tür des Tors.
  bool leaving = false;

  /// Laufphase für die Beinchen-Animation.
  double step = 0;

  bool grown(HerdConfig c) => age >= c.growTime;

  /// Größe 0..1 relativ zu einem ausgewachsenen Tier.
  double scale(HerdConfig c) =>
      c.babyScale + (1 - c.babyScale) * math.min(1.0, age / c.growTime);

  double radius(HerdConfig c) => c.bodyRadius * scale(c);

  bool get standing => idle > 0 || inLove > 0;
}

/// Ein aufsteigendes Herz über einem verliebten Paar.
class Heart {
  Heart(this.x, this.y, this.drift, this.size);
  double x, y;
  final double drift;
  final double size;
  double age = 0;
}

class _Love {
  _Love(this.a, this.b, this.timer, this.extraBirths, this.pending);
  final Animal a, b;
  double timer;
  final int extraBirths;
  final int pending;
}

class Herd {
  Herd({this.config = herdConfig, math.Random? random})
    : rng = random ?? math.Random();

  HerdConfig config;
  final math.Random rng;

  final List<Animal> animals = [];
  final List<Heart> hearts = [];
  final List<_Love> _loves = [];
  final Map<int, double> _bumps = {};
  int _nextId = 0;
  int _arrived = 0;

  /// Breite durch Höhe des Geheges. Die Ansicht setzt es über [resize].
  double aspect = 2.6;

  /// Höhe der Tor-Tür am linken Zaun (0 = oben, 1 = unten).
  double doorY = 0.5;

  /// Platz in den Behausungen. Mehr Tiere werden nicht geboren.
  int capacity = 0;

  /// Faktor für die Liebeschance bei einer Kollision (maximal 100 %).
  double loveChanceMultiplier = 1;

  /// Zusätzliche Jungtiere pro neuer Liebeskollision.
  int extraBirths = 0;

  /// Alle bisher geborenen Jungtiere.
  int births = 0;

  int get count => animals.length;

  /// Tiere, die gerade zum Tor laufen.
  int get leavingCount => animals.where((a) => a.leaving).length;

  /// Jungtiere, die gerade unterwegs sind (Paar mit Herzen).
  int get _pending => _loves.fold(0, (sum, love) => sum + love.pending);

  /// Freie Plätze in den Behausungen.
  int get freeSpace => math.max(0, capacity - count);

  /// Gehege mit neuem Seitenverhältnis: Tiere bleiben an ihrer relativen
  /// Stelle.
  void resize(double newAspect) {
    if (newAspect <= 0 || (newAspect - aspect).abs() < 1e-6) return;
    final f = newAspect / aspect;
    for (final a in animals) {
      a.x *= f;
    }
    for (final h in hearts) {
      h.x *= f;
    }
    aspect = newAspect;
  }

  /// Ein Tier ins Gehege setzen, ohne Ort zufällig. Ausgewachsene Tiere
  /// sind zusätzlich bis zu [ageSpread] Sekunden älter, damit nicht alle
  /// gleichzeitig zum Tor laufen.
  Animal spawn({
    double? x,
    double? y,
    bool baby = false,
    double ageSpread = 0,
  }) {
    final r = config.bodyRadius;
    final a = Animal(
      id: _nextId++,
      x: (x ?? r + rng.nextDouble() * (aspect - 2 * r)).clamp(r, aspect - r),
      y: (y ?? r + rng.nextDouble() * (1 - 2 * r)).clamp(r, 1 - r),
      heading: rng.nextDouble() * math.pi * 2,
      age: baby ? 0 : config.growTime + rng.nextDouble() * ageSpread,
    );
    a.turnTimer = config.turnInterval * (0.5 + rng.nextDouble());
    animals.add(a);
    return a;
  }

  /// Herde auf [n] Tiere bringen (zum Laden eines Spielstands).
  void setCount(int n, {double ageSpread = 0}) {
    n = math.max(0, n);
    // Tiere auf dem Weg ins Tor bleiben, sie sind schon im Tor angemeldet.
    for (var i = animals.length - 1; i >= 0 && animals.length > n; i--) {
      if (!animals[i].leaving) animals.removeAt(i);
    }
    while (animals.length < n) {
      spawn(ageSpread: ageSpread);
    }
  }

  /// Ein ausgewachsenes Tier sofort aus dem Gehege nehmen. Nimmt das
  /// älteste, das gerade nicht verliebt ist.
  Animal? takeAnimal() {
    final a = _oldestFree(0);
    if (a != null) animals.remove(a);
    return a;
  }

  Animal? _oldestFree(double minFarmTime) {
    Animal? best;
    for (final a in animals) {
      if (a.leaving || a.inLove > 0) continue;
      if (a.age < config.growTime + minFarmTime) continue;
      if (best == null || a.age > best.age) best = a;
    }
    return best;
  }

  /// Das älteste Tier, das schon [farmTime] Sekunden ausgewachsen auf der
  /// Farm ist und ins Tor darf, oder null.
  Animal? nextReady(double farmTime) => _oldestFree(farmTime);

  /// Sekunden, bis das nächste Tier [farmTime] Sekunden ausgewachsen ist,
  /// oder null ohne Tiere.
  double? nextReadyIn(double farmTime) {
    double? best;
    for (final a in animals) {
      if (a.leaving) continue;
      final left = math.max(0.0, config.growTime + farmTime - a.age);
      if (best == null || left < best) best = left;
    }
    return best;
  }

  /// Tier [a] läuft jetzt zur Tür des Tors.
  void sendToGate(Animal a) {
    a
      ..leaving = true
      ..idle = 0
      ..inLove = 0;
  }

  /// Tiere, die seit dem letzten Aufruf durch die Tür ins Tor gelaufen sind.
  int takeArrived() {
    final n = _arrived;
    _arrived = 0;
    return n;
  }

  void clear() {
    animals.clear();
    hearts.clear();
    _loves.clear();
    _bumps.clear();
    births = 0;
    _arrived = 0;
  }

  void update(double dt) {
    _move(dt);
    _collide(dt);
    _updateLoves(dt);
    _updateHearts(dt);
  }

  bool _ready(Animal a) =>
      a.grown(config) && !a.leaving && a.inLove <= 0 && a.loveCooldown <= 0;

  void _move(double dt) {
    final c = config;
    final attract = c.attractionRange > 0 && capacity - count - _pending > 0;
    for (final a in List.of(animals)) {
      a.age += dt;
      if (a.loveCooldown > 0) a.loveCooldown -= dt;
      if (a.leaving) {
        _walkToDoor(a, dt);
        continue;
      }
      if (a.inLove > 0) continue;
      if (a.idle > 0) {
        a.idle -= dt;
        continue;
      }
      a.turnTimer -= dt;
      if (a.turnTimer <= 0) {
        a.turnTimer = c.turnInterval * (0.5 + rng.nextDouble());
        if (rng.nextDouble() < c.idleChance) {
          a.idle = c.idleDuration * (0.5 + rng.nextDouble());
          continue;
        }
        a.heading += (rng.nextDouble() * 2 - 1) * c.turnSpread;
      }
      if (attract && _ready(a)) _turnToMate(a, dt);
      final speed = c.walkSpeed * (a.grown(c) ? 1 : c.babySpeedFactor);
      a.x += math.cos(a.heading) * speed * dt;
      a.y += math.sin(a.heading) * speed * dt;
      a.step += speed * dt;
      _keepInside(a);
    }
  }

  /// Zum nächsten Tier hindrehen, das auch bereit ist.
  void _turnToMate(Animal a, double dt) {
    Animal? best;
    var bestD = config.attractionRange * config.attractionRange;
    for (final b in animals) {
      if (identical(a, b) || !_ready(b)) continue;
      final dx = b.x - a.x, dy = b.y - a.y;
      final d = dx * dx + dy * dy;
      if (d < bestD) {
        bestD = d;
        best = b;
      }
    }
    if (best == null) return;
    final want = math.atan2(best.y - a.y, best.x - a.x);
    var diff = (want - a.heading) % (math.pi * 2);
    if (diff > math.pi) diff -= math.pi * 2;
    final turn = config.attractionTurn * dt;
    a.heading += diff.clamp(-turn, turn);
  }

  void _walkToDoor(Animal a, double dt) {
    final c = config;
    final dx = -a.x, dy = doorY - a.y;
    final d = math.sqrt(dx * dx + dy * dy);
    final speed = c.walkSpeed * c.leaveSpeedFactor;
    if (d <= speed * dt + a.radius(c) * 0.5) {
      animals.remove(a);
      _arrived++;
      return;
    }
    a.heading = math.atan2(dy, dx);
    a.x += dx / d * speed * dt;
    a.y += dy / d * speed * dt;
    a.step += speed * dt;
  }

  /// An den Zäunen abprallen.
  void _keepInside(Animal a) {
    final r = a.radius(config);
    if (a.x < r) {
      a.x = r;
      a.heading = math.pi - a.heading;
    } else if (a.x > aspect - r) {
      a.x = aspect - r;
      a.heading = math.pi - a.heading;
    }
    if (a.y < r) {
      a.y = r;
      a.heading = -a.heading;
    } else if (a.y > 1 - r) {
      a.y = 1 - r;
      a.heading = -a.heading;
    }
  }

  static int _pairKey(Animal a, Animal b) =>
      a.id < b.id ? a.id * 100003 + b.id : b.id * 100003 + a.id;

  void _collide(double dt) {
    final c = config;
    if (_bumps.isNotEmpty) {
      _bumps.updateAll((_, t) => t - dt);
      _bumps.removeWhere((_, t) => t <= 0);
    }
    for (var i = 0; i < animals.length; i++) {
      final a = animals[i];
      if (a.leaving) continue;
      for (var j = i + 1; j < animals.length; j++) {
        final b = animals[j];
        if (b.leaving) continue;
        final dx = b.x - a.x, dy = b.y - a.y;
        final min = a.radius(c) + b.radius(c);
        final d2 = dx * dx + dy * dy;
        if (d2 >= min * min) continue;
        final key = _pairKey(a, b);
        if (_bumps.containsKey(key)) continue;
        if (_canLove(a, b) &&
            rng.nextDouble() <
                (c.loveChance * loveChanceMultiplier).clamp(0, 1)) {
          _fallInLove(a, b);
        } else {
          _bump(a, b, dx, dy, math.sqrt(d2), min);
        }
        _bumps[key] = c.bumpCooldown;
      }
    }
  }

  bool _canLove(Animal a, Animal b) =>
      _ready(a) && _ready(b) && capacity - count - _pending > 0;

  /// Einfacher Zusammenstoß: beide laufen voneinander weg.
  void _bump(Animal a, Animal b, double dx, double dy, double d, double min) {
    final away = d > 1e-9 ? math.atan2(dy, dx) : rng.nextDouble() * math.pi * 2;
    if (a.inLove <= 0) {
      a.heading = away + math.pi;
      a.idle = 0;
    }
    if (b.inLove <= 0) {
      b.heading = away;
      b.idle = 0;
    }
    final push = (min - d) / 2 + 1e-4;
    final ux = math.cos(away), uy = math.sin(away);
    if (a.inLove <= 0) {
      a.x -= ux * push;
      a.y -= uy * push;
      _keepInside(a);
    }
    if (b.inLove <= 0) {
      b.x += ux * push;
      b.y += uy * push;
      _keepInside(b);
    }
  }

  void _fallInLove(Animal a, Animal b) {
    final c = config;
    final bonus = math.max(0, extraBirths);
    final pending = math.min(c.minBirths + bonus, capacity - count - _pending);
    a.inLove = b.inLove = c.heartDelay;
    a.idle = b.idle = 0;
    // Einander zuwenden.
    a.heading = math.atan2(b.y - a.y, b.x - a.x);
    b.heading = a.heading + math.pi;
    _loves.add(_Love(a, b, c.heartDelay, bonus, pending));
    final mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2;
    for (var k = 0; k < c.heartCount; k++) {
      hearts.add(
        Heart(
          mx + (rng.nextDouble() - 0.5) * c.bodyRadius,
          my - c.bodyRadius,
          (rng.nextDouble() - 0.5) * 0.12,
          0.6 + rng.nextDouble() * 0.6,
        )..age = -k * c.heartDelay / (c.heartCount + 1),
      );
    }
  }

  void _updateLoves(double dt) {
    final c = config;
    for (final a in animals) {
      if (a.inLove > 0) a.inLove -= dt;
    }
    for (final l in List.of(_loves)) {
      l.timer -= dt;
      if (l.timer > 0) continue;
      _loves.remove(l);
      final parentsHere = animals.contains(l.a) && animals.contains(l.b);
      final wanted =
          c.minBirths +
          rng.nextInt(math.max(1, c.maxBirths - c.minBirths + 1)) +
          l.extraBirths;
      final n = parentsHere
          ? math.min(wanted, math.max(0, freeSpace - _pending))
          : 0;
      final mx = (l.a.x + l.b.x) / 2, my = (l.a.y + l.b.y) / 2;
      for (var k = 0; k < n; k++) {
        final ang = rng.nextDouble() * math.pi * 2;
        final baby = spawn(
          x: mx + math.cos(ang) * c.bodyRadius,
          y: my + math.sin(ang) * c.bodyRadius,
          baby: true,
        );
        baby.heading = ang;
      }
      births += n;
      for (final p in [l.a, l.b]) {
        p.inLove = 0;
        p.loveCooldown = c.loveCooldown;
      }
      // Eltern laufen auseinander.
      final away = math.atan2(l.b.y - l.a.y, l.b.x - l.a.x);
      l.a.heading = away + math.pi;
      l.b.heading = away;
    }
  }

  void _updateHearts(double dt) {
    final life = config.heartLife;
    for (final h in hearts) {
      h.age += dt;
      if (h.age > 0) {
        h.y -= 0.25 * dt;
        h.x += h.drift * dt;
      }
    }
    hearts.removeWhere((h) => h.age >= life);
  }
}
