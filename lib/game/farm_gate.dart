import 'dart:math' as math;

import 'config/game_config.dart';

/// Ein Tier auf dem Weg ins Tor.
class GateWalker {
  GateWalker({required this.fromX, required this.fromY});

  /// Startpunkt auf der Weide, normiert (0..1 über die Breite bzw. Höhe der
  /// Wiese). Echte Tiere auf der Weide können hier ihre Position übergeben.
  final double fromX, fromY;

  /// Weg zum Tor, 0 = Weide, 1 = im Tor.
  double t = 0;
}

/// Ein fertiger Dönerspieß am Ausgang des Tors.
class GateSpit {
  GateSpit(this.id, this.slot);

  /// Fortlaufende Nummer, stabil für Widget-Keys.
  final int id;

  /// Platz auf der Ablage (0, 1, 2, ...), bleibt beim Einsammeln anderer
  /// Spieße erhalten, damit nichts springt.
  final int slot;

  /// Sekunden seit dem Herauskommen (für die Auswurf-Animation).
  double age = 0;
}

/// Das Tor auf der Wiese: Tiere laufen hinein, am Ende kommt ein Dönerspieß
/// heraus, den der Spieler antippt. Reine Logik ohne Widgets.
///
/// Schnittstelle für andere Teile der Farm:
/// - [hasRoom] fragen, bevor ein Tier losgeschickt wird,
/// - [send] schickt ein Tier los (mit seiner Position auf der Weide),
/// - [output] sind die Spieße am Ausgang, [GameState.collectGateSpit]
///   sammelt sie ein.
class FarmGate {
  /// Tiere auf dem Weg zum Tor.
  final List<GateWalker> walkers = [];

  /// Restzeit in Sekunden je Tier, das gerade im Tor ist.
  final List<double> inside = [];

  /// Fertige Spieße am Ausgang.
  final List<GateSpit> output = [];

  int _nextId = 0;

  /// Spieße, die schon unterwegs, im Tor oder am Ausgang sind.
  int pending(GameConfig c) =>
      (walkers.length + inside.length) * c.gateSpitsPerAnimal + output.length;

  /// Passt noch ein Tier in die Kette, ohne dass der Ausgang überläuft?
  bool hasRoom(GameConfig c) =>
      pending(c) + c.gateSpitsPerAnimal <= c.gateOutputCapacity;

  /// Ein Tier läuft von ([fromX], [fromY]) zum Tor.
  void send({double fromX = 0.2, double fromY = 0.5}) {
    walkers.add(GateWalker(fromX: fromX, fromY: fromY));
  }

  void update(double dt, GameConfig c) {
    final walk = math.max(0.01, c.gateWalkSeconds);
    for (var i = walkers.length - 1; i >= 0; i--) {
      walkers[i].t += dt / walk;
      if (walkers[i].t >= 1) {
        walkers.removeAt(i);
        inside.add(c.gateProcessSeconds);
      }
    }
    for (var i = inside.length - 1; i >= 0; i--) {
      inside[i] -= dt;
      if (inside[i] <= 0) {
        inside.removeAt(i);
        for (var k = 0; k < c.gateSpitsPerAnimal; k++) {
          _emit();
        }
      }
    }
    for (final s in output) {
      s.age += dt;
    }
  }

  void _emit() {
    var slot = 0;
    while (output.any((s) => s.slot == slot)) {
      slot++;
    }
    output.add(GateSpit(_nextId++, slot));
  }

  /// Spieß [id] vom Ausgang nehmen. Gibt 1 zurück, wenn es ihn gab.
  int take(int id) {
    final before = output.length;
    output.removeWhere((s) => s.id == id);
    return before - output.length;
  }

  /// Alle Spieße vom Ausgang nehmen.
  int takeAll() {
    final n = output.length;
    output.clear();
    return n;
  }

  /// Spielstand laden: Alles, was unterwegs war, liegt fertig am Ausgang.
  void restore(int spits) {
    clear();
    for (var i = 0; i < spits; i++) {
      _emit();
    }
    for (final s in output) {
      s.age = 10;
    }
  }

  void clear() {
    walkers.clear();
    inside.clear();
    output.clear();
  }
}
