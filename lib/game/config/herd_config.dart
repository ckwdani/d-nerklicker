/// Werte der Tierherde auf der Farm: Laufen, Kollisionen, Nachwuchs.
///
/// Längen und Geschwindigkeiten zählen in Weidehöhen (1 = so hoch wie die
/// Weide), damit die Herde auf Handy und breitem Bildschirm gleich wirkt.
library;

class HerdConfig {
  const HerdConfig({
    this.startAnimals = 2,
    this.startCapacity = 6,
    this.walkSpeed = 0.05,
    this.babySpeedFactor = 1.4,
    this.turnInterval = 2.5,
    this.turnSpread = 1.4,
    this.idleChance = 0.3,
    this.idleDuration = 1.5,
    this.bodyRadius = 0.035,
    this.babyScale = 0.55,
    this.growTime = 25,
    this.loveChance = 0.35,
    this.loveCooldown = 15,
    this.bumpCooldown = 1.2,
    this.heartDelay = 1.2,
    this.heartCount = 5,
    this.heartLife = 1.6,
    this.minBirths = 2,
    this.maxBirths = 3,
  });

  /// So viele Tiere laufen auf einer neuen Farm herum.
  final int startAnimals;

  /// Platz in den Behausungen, solange die Farm keine eigene Kapazität
  /// vorgibt. Mehr Tiere als Platz werden nie geboren.
  final int startCapacity;

  /// Laufgeschwindigkeit eines ausgewachsenen Tiers (Weidehöhen pro Sekunde).
  final double walkSpeed;

  /// Jungtiere wuseln so viel schneller herum.
  final double babySpeedFactor;

  /// Im Schnitt nach so vielen Sekunden schlägt ein Tier eine neue
  /// Richtung ein.
  final double turnInterval;

  /// Höchste Richtungsänderung beim Abbiegen in rad (nach links oder rechts).
  final double turnSpread;

  /// Chance, beim Abbiegen stattdessen kurz stehen zu bleiben und zu grasen.
  final double idleChance;

  /// So lange bleibt ein grasendes Tier stehen (Sekunden).
  final double idleDuration;

  /// Radius eines ausgewachsenen Tiers für Kollisionen (Weidehöhen).
  final double bodyRadius;

  /// Größe eines neugeborenen Tiers im Verhältnis zu einem ausgewachsenen.
  final double babyScale;

  /// Sekunden, bis ein Jungtier ausgewachsen ist. Erst dann kann es sich
  /// verlieben.
  final double growTime;

  /// Chance, dass aus einer Kollision zweier ausgewachsener Tiere Liebe
  /// wird. Sonst prallen sie nur voneinander ab.
  final double loveChance;

  /// Nach Nachwuchs brauchen beide Eltern so viele Sekunden Pause.
  final double loveCooldown;

  /// Nach einem einfachen Zusammenstoß ignoriert ein Paar sich so lange,
  /// damit es nicht sofort wieder kollidiert.
  final double bumpCooldown;

  /// So lange stehen die Verliebten mit Herzen da, bevor der Nachwuchs
  /// erscheint (Sekunden).
  final double heartDelay;

  /// Herzen, die bei einer Liebeskollision aufsteigen.
  final int heartCount;

  /// Lebensdauer eines Herzens (Sekunden).
  final double heartLife;

  /// Nachwuchs pro Liebeskollision: zufällig zwischen [minBirths] und
  /// [maxBirths], aber nie mehr als in den Behausungen frei ist.
  final int minBirths;
  final int maxBirths;

  HerdConfig copyWith({
    int? startAnimals,
    int? startCapacity,
    double? walkSpeed,
    double? loveChance,
    double? loveCooldown,
    double? growTime,
    int? minBirths,
    int? maxBirths,
  }) {
    return HerdConfig(
      startAnimals: startAnimals ?? this.startAnimals,
      startCapacity: startCapacity ?? this.startCapacity,
      walkSpeed: walkSpeed ?? this.walkSpeed,
      babySpeedFactor: babySpeedFactor,
      turnInterval: turnInterval,
      turnSpread: turnSpread,
      idleChance: idleChance,
      idleDuration: idleDuration,
      bodyRadius: bodyRadius,
      babyScale: babyScale,
      growTime: growTime ?? this.growTime,
      loveChance: loveChance ?? this.loveChance,
      loveCooldown: loveCooldown ?? this.loveCooldown,
      bumpCooldown: bumpCooldown,
      heartDelay: heartDelay,
      heartCount: heartCount,
      heartLife: heartLife,
      minBirths: minBirths ?? this.minBirths,
      maxBirths: maxBirths ?? this.maxBirths,
    );
  }
}

/// Standardwerte der Herde.
const herdConfig = HerdConfig();
