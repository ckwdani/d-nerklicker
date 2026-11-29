/// Werte der Tierherde auf der Farm: Laufen, Kollisionen, Nachwuchs.
/// Startherde und Platz kommen aus [GameConfig] (`farmStartAnimals`,
/// `farmAnimalCapacity`).
///
/// Längen und Geschwindigkeiten zählen in Gehegehöhen (1 = so hoch wie das
/// Gehege), damit die Herde auf Handy und breitem Bildschirm gleich wirkt.
library;

class HerdConfig {
  const HerdConfig({
    this.walkSpeed = 0.13,
    this.babySpeedFactor = 1.4,
    this.turnInterval = 2.5,
    this.turnSpread = 1.4,
    this.idleChance = 0.3,
    this.idleDuration = 1.5,
    this.bodyRadius = 0.08,
    this.babyScale = 0.55,
    this.growTime = 15,
    this.loveChance = 0.6,
    this.loveCooldown = 8,
    this.bumpCooldown = 1.2,
    this.heartDelay = 1.2,
    this.heartCount = 5,
    this.heartLife = 1.6,
    this.minBirths = 2,
    this.maxBirths = 3,
    this.attractionRange = 0.9,
    this.attractionTurn = 2.5,
    this.leaveSpeedFactor = 1.4,
  });

  /// Laufgeschwindigkeit eines ausgewachsenen Tiers (Gehegehöhen pro Sekunde).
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

  /// Radius eines ausgewachsenen Tiers für Kollisionen (Gehegehöhen).
  final double bodyRadius;

  /// Größe eines neugeborenen Tiers im Verhältnis zu einem ausgewachsenen.
  final double babyScale;

  /// Sekunden, bis ein Jungtier ausgewachsen ist. Erst dann kann es sich
  /// verlieben.
  final double growTime;

  /// Basis-Chance, dass aus einer Kollision zweier ausgewachsener Tiere Liebe
  /// wird. [Herd.loveChanceMultiplier] skaliert sie bis maximal 100 %.
  /// Sonst prallen die Tiere nur voneinander ab.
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

  /// Basis-Nachwuchs pro Liebeskollision: zufällig zwischen [minBirths] und
  /// [maxBirths], plus [Herd.extraBirths] beim Verlieben; nie mehr als Platz ist.
  final int minBirths;
  final int maxBirths;

  /// Ausgewachsene Tiere ohne Liebespause spüren andere bis zu dieser
  /// Entfernung (Gehegehöhen) und laufen auf das nächste zu. So stoßen sie
  /// öfter zusammen. Nur solange in den Behausungen Platz ist.
  final double attractionRange;

  /// So schnell dreht sich ein Tier zu seinem Schwarm hin (rad/s).
  final double attractionTurn;

  /// Tiere auf dem Weg ins Tor laufen so viel schneller.
  final double leaveSpeedFactor;

  HerdConfig copyWith({
    double? walkSpeed,
    double? loveChance,
    double? loveCooldown,
    double? growTime,
    int? minBirths,
    int? maxBirths,
    double? attractionRange,
    double? leaveSpeedFactor,
  }) {
    return HerdConfig(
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
      attractionRange: attractionRange ?? this.attractionRange,
      attractionTurn: attractionTurn,
      leaveSpeedFactor: leaveSpeedFactor ?? this.leaveSpeedFactor,
    );
  }
}

/// Standardwerte der Herde.
const herdConfig = HerdConfig();
