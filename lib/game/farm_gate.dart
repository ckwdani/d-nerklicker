import 'config/game_config.dart';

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
/// - [reserve] reserviert Platz, während das Tier über die Weide läuft;
///   [enter] übernimmt es, sobald es die Tür erreicht,
/// - [output] sind die Spieße am Ausgang, [GameState.collectGateSpit]
///   sammelt sie ein.
class FarmGate {
  /// Tiere auf dem Weg zum Tor.
  int reserved = 0;

  /// Restzeit in Sekunden je Tier, das gerade im Tor ist.
  final List<double> inside = [];

  /// Fertige Spieße am Ausgang.
  final List<GateSpit> output = [];

  int _nextId = 0;

  /// Spieße, die schon unterwegs, im Tor oder am Ausgang sind.
  int pending(GameConfig c) =>
      (reserved + inside.length) * c.gateSpitsPerAnimal + output.length;

  /// Passt noch ein Tier in die Kette, ohne dass der Ausgang überläuft?
  bool hasRoom(GameConfig c) =>
      pending(c) + c.gateSpitsPerAnimal <= c.gateOutputCapacity;

  /// Reserve room while the animal walks visibly through the herd.
  void reserve() => reserved++;

  /// The animal has reached the door.
  void enter(GameConfig c) {
    if (reserved > 0) reserved--;
    inside.add(c.gateProcessSeconds);
  }

  void update(double dt, GameConfig c) {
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
    reserved = 0;
    inside.clear();
    output.clear();
  }
}
