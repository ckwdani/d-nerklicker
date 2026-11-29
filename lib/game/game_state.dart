import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../strings/feedback.dart';
import 'config.dart';
import 'config/herd_config.dart';
import 'farm/herd.dart';
import 'farm_gate.dart';

export '../strings/money.dart' show formatEuro;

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
    this.counter, {
    this.withCutter = false,
  });

  factory ShopLayout.fromSize(Size s, {bool withCutter = false}) {
    final wide = s.width >= 900;
    final header = wide
        ? (s.height * 0.195).clamp(110.0, 215.0)
        : math.min(144.0, s.height * 0.24);
    final footer = wide
        ? (s.height * 0.13).clamp(80.0, 140.0)
        : math.min(100.0, s.height * 0.17);
    final stage = Rect.fromLTRB(
      wide ? s.width * 0.185 : 0,
      header,
      wide ? s.width * 0.67 : s.width,
      math.max(header + 1, s.height - footer),
    );
    final rt = math.min(stage.width * 0.19, stage.height * 0.24);
    return ShopLayout._(
      s,
      stage.left + stage.width * (withCutter && !wide ? 0.64 : 0.60),
      stage.top + stage.height * 0.17,
      stage.top + stage.height * 0.74,
      rt,
      rt * 0.6842,
      0.10,
      stage.top + stage.height * 0.85 + 26,
      withCutter: withCutter,
    );
  }

  /// Steht hinten der Spieß des Geräts?
  final bool withCutter;

  final Size size;

  bool get isWide => size.width >= 900;
  double get headerHeight => isWide
      ? (size.height * 0.195).clamp(110.0, 215.0)
      : math.min(144.0, size.height * 0.24);
  double get footerHeight => isWide
      ? (size.height * 0.13).clamp(80.0, 140.0)
      : math.min(100.0, size.height * 0.17);
  Rect get stageBounds => Rect.fromLTRB(
    isWide ? size.width * 0.185 : 0,
    headerHeight,
    isWide ? size.width * 0.67 : size.width,
    math.max(headerHeight + 1, size.height - footerHeight),
  );
  Rect get menuBounds => isWide
      ? Rect.fromLTRB(0, headerHeight, size.width * 0.185, stageBounds.bottom)
      : Rect.zero;
  Rect get upgradesBounds => isWide
      ? Rect.fromLTRB(
          size.width * 0.67,
          headerHeight + stageBounds.height * 0.05,
          size.width - 24,
          stageBounds.bottom - stageBounds.height * 0.10,
        )
      : Rect.zero;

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

  /// Lage des hinteren Spießes, den nur der Gerät bedient: kleiner, höher
  /// (auf einer Wandkonsole) und links neben dem Hauptgrill.
  late final ShopLayout backSpit = _backSpit();

  ShopLayout _backSpit() {
    final m = skewerZone.left;
    var rt2 = rt * ((m - 44) / (2.3 * rt)).clamp(0.30, 0.55);
    final gap = (0.12 * m).clamp(4.0, 56.0);
    var cx2 = m - 1.15 * rt2 - gap;
    // Schiene des Geräts darf nicht aus dem Bild ragen.
    double rail(double cx, double r) =>
        cx - 1.15 * r - 16 * (r / 60).clamp(0.55, 1.0);
    double minRail(double r) => 17 * (r / 60).clamp(0.55, 1.0) + 6;
    final short = minRail(rt2) - rail(cx2, rt2);
    if (short > 0) {
      final shift = math.min(short, gap - 4);
      cx2 += shift;
      while (rt2 > 8 && rail(cx2, rt2) < minRail(rt2)) {
        rt2 *= 0.95;
      }
    }
    final top2 = size.height * 0.35, bot2 = size.height * 0.60;
    final caseBottom = bot2 + 0.55 * rt2;
    final scale = (rt2 / 60).clamp(0.55, 1.0);
    return ShopLayout._(
      size,
      cx2,
      top2,
      bot2,
      rt2,
      rt2 * 0.58,
      t,
      // trayY (= counter - 26) liegt auf dem Boden des hinteren Gehäuses.
      caseBottom - 18 * scale + 26,
    );
  }

  /// Gehäuse des hinteren Grills (enger als [skewerZone]).
  Rect get backCase => Rect.fromLTRB(
    cx - 1.15 * rt,
    top - 0.5 * rt,
    cx + 1.15 * rt,
    bot + 0.55 * rt,
  );

  /// Skalierung der festen Pixelmaße des Geräts am hinteren Spieß.
  double get cutterScale => (rt / 60).clamp(0.55, 1.0);

  /// Schiene des Geräts links neben dem hinteren Gehäuse.
  double get cutterRailX => backCase.left - 16 * cutterScale;
}

/// Zweiter Spieß im Hintergrund: Nur der Gerät schneidet hier, er nutzt
/// sich ab und braucht dann einen neuen Spieß vom Lager oder aus dem Kauf.
class CutterSpit {
  CutterSpit({this.meatLeft = 1}) {
    _startVisual(meatLeft);
  }

  /// Restfleisch: 1 = voll, 0 = leer.
  double meatLeft;

  /// Garzustand und Farbrauschen je Segment, wie beim Hauptspieß.
  Float32List done = Float32List(0), noise = Float32List(0);

  /// Eigene Drehung, leicht versetzt zum Hauptspieß.
  double rot = math.pi * 0.7;

  bool get empty => meatLeft <= 0;

  double _shown = 0, _wearPerSecond = 0;
  bool _pending = false;

  /// Sichtbarer Radius-Faktor, der Abnutzung weich hinterherläuft.
  double get shownMeatScale => _shown <= 0 ? 0 : 0.3 + 0.7 * _shown;

  void _startVisual(double fill) {
    _shown = fill;
    _wearPerSecond = fill / GameState._minSpitSeconds;
    _pending = false;
  }

  void build(int cols, int rows, math.Random rng) {
    final n = cols * rows;
    done = Float32List(n)..fillRange(0, n, 1);
    final rowNoise = List.generate(rows, (_) => rng.nextDouble() * 2 - 1);
    noise = Float32List(n);
    for (var id = 0; id < n; id++) {
      noise[id] =
          rowNoise[id % rows] * 0.75 + (rng.nextDouble() * 2 - 1) * 0.25;
    }
  }

  void refill() {
    meatLeft = 1;
    done.fillRange(0, done.length, 1);
    if (_shown <= 0) {
      _startVisual(1);
    } else {
      _pending = true;
    }
  }

  void reset() {
    meatLeft = 1;
    done.fillRange(0, done.length, 1);
    _startVisual(1);
  }

  void updateVisual(double dt) {
    final target = _pending ? 0.0 : meatLeft;
    _shown = math.max(target, _shown - dt * _wearPerSecond);
    if (_pending && _shown <= 0) _startVisual(empty ? 0 : 1);
  }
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
  FloatText(this.text, this.x, this.y, this.color, {this.isSale = false});
  final String text;
  final double x, y;
  final Color color;
  final bool isSale;
  double t = 0;
}

/// Ein Dürüm: wartet, bis die Späne in der Schale liegen, wird daraus
/// gerollt und fliegt dann zum Zähler.
class Flyer {
  Flyer(this.x, this.y, this.startAt, [this.amount = 1]);
  final double x, y;

  /// So viele Dürüm bringt dieser Flug auf die Theke.
  int amount;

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

/// Result of the latest knife movement, not the eventual portion score.
enum ShavingContact { none, unchanged, crisp, raw }

class CellHit {
  const CellHit(this.j, this.k);
  final int j, k;
}

enum CutResult { scored, tooShort, tooRaw, missed }

enum PortionOutcome { raw, fresh, extra }

class _Stroke {
  _Stroke(this.last, this.id);
  Offset last;
  final int id;

  /// Ziehrichtung: 1 = nach unten, -1 = nach oben, 0 = noch offen.
  int dir = 0;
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
    Map<String, int>? levels,
    this.money = 0,
    this.satisfaction = 0,
    this.meatLeft = 1,
    this.stock = 0,
    int? farmAnimals,
    this.farmTimer = 0,
    this.spits = 0,
    double cutterMeatLeft = 1,
    int gateSpits = 0,
    int farmWarehouse = 0,
    double truckProgress = 0,
    bool farmMeatActive = false,
    bool cutterFarmMeatActive = false,
    bool farmSupplyLost = false,
    double farmQualityPenalty = 0,
    Map<String, double>? restaurants,
    HerdConfig herdConfig = herdConfig,
    Iterable<String> researchedTraits = const [],
    GeneCross? activeCross,
  }) : rng = random ?? math.Random(),
       levels = levels ?? {},
       researchedTraits = {
         for (final id in researchedTraits)
           if (geneTraits.any((t) => t.id == id)) id,
       },
       activeCross = activeCross,
       _baseHerdConfig = herdConfig,
       restaurants = {
         for (final e in (restaurants ?? const <String, double>{}).entries)
           if (siteById(e.key) != null) e.key: math.max(0.0, e.value),
       },
       cutterSpit = CutterSpit(meatLeft: cutterMeatLeft) {
    _farmPopulation = math.max(0, farmAnimals ?? config.farmStartAnimals);
    this.farmWarehouse = math.max(0, farmWarehouse);
    this.truckProgress = truckProgress.clamp(0.0, 1.0);
    _farmMeatActive = farmMeatActive;
    _cutterFarmMeatActive = cutterFarmMeatActive;
    _farmSupplyLost = farmSupplyLost;
    _farmQualityPenalty = math.max(0.0, farmQualityPenalty);
    if (!geneticsUnlocked(this.levels) ||
        activeCross == null ||
        !activeCross.traits.every(this.researchedTraits.contains) ||
        ![activeCross.parentA, activeCross.parentB].every(
          (id) =>
              geneSpecies.take(config.animalTier + 1).any((s) => s.id == id),
        )) {
      this.activeCross = null;
    }
    config = _withGenes(config);
    herd = Herd(config: herdConfig, random: rng);
    _syncGeneHerd();
    // Ohne gespeicherte Herde (neue Farm, alter Spielstand) gibt es die
    // Startherde.
    if (config.farmOwned) {
      _farmPopulation = math.min(_farmPopulation, config.farmAnimalCapacity);
      herd.capacity = math.min(config.farmAnimalCapacity, _drawnHerdLimit);
      herd.setCount(math.min(_farmPopulation, _drawnHerdLimit));
    }
    shownDoener = doener;
    _startSpitVisual(meatLeft);
    _buildGrid();
    _syncFarm();
    if (config.farmOwned) gate.restore(gateSpits);
    _farmSupplyWasActive = farmQualityAvailable || farmSupplyLost;
  }

  /// Aktuelle Spielwerte. Zum Ändern [applyConfig] nutzen.
  GameConfig config;
  final math.Random rng;

  /// Gekaufte Upgrade-Stufen je Upgrade-ID.
  final Map<String, int> levels;

  final Set<String> researchedTraits;
  GeneCross? activeCross;
  final HerdConfig _baseHerdConfig;

  /// Erforschung wirkt unmittelbar; die aktive Zuchtlinie verstärkt nur
  /// ihre ausgewählten Merkmale. Die Chimäre verdoppelt beide Wirkungen.
  int geneStrength(String id) {
    if (!geneticsUnlocked(levels) || !researchedTraits.contains(id)) return 0;
    final rank = 1 + (activeCross?.traits.contains(id) == true ? 1 : 0);
    if (id == 'chimaere') return rank;
    return rank * (researchedTraits.contains('chimaere') ? 2 : 1);
  }

  bool canResearchTrait(String id) {
    if (!geneticsUnlocked(levels) || researchedTraits.contains(id)) {
      return false;
    }
    final traits = geneTraits.where((t) => t.id == id);
    if (traits.isEmpty) return false;
    final trait = traits.first;
    return money >= trait.cost &&
        trait.requires.every(researchedTraits.contains);
  }

  bool researchTrait(String id) {
    if (!canResearchTrait(id)) return false;
    money -= geneTrait(id).cost;
    researchedTraits.add(id);
    applyConfig(_withGenes(buildConfig(levels)));
    onChanged?.call();
    return true;
  }

  bool canCrossGenes(String parentA, String parentB, List<String> traits) {
    if (!geneticsUnlocked(levels) ||
        traits.length > GeneticsConfig.crossTraitSlots ||
        traits.toSet().length != traits.length ||
        !traits.every(researchedTraits.contains) ||
        money < GeneticsConfig.crossCost(traits.length)) {
      return false;
    }
    final available = geneSpecies.take(config.animalTier + 1).map((s) => s.id);
    if (!available.contains(parentA) || !available.contains(parentB)) {
      return false;
    }
    final current = activeCross;
    return current == null ||
        current.parentA != parentA ||
        current.parentB != parentB ||
        !current.traits.toSet().containsAll(traits) ||
        current.traits.length != traits.length;
  }

  bool crossGenes(String parentA, String parentB, List<String> traits) {
    if (!canCrossGenes(parentA, parentB, traits)) return false;
    money -= GeneticsConfig.crossCost(traits.length);
    activeCross = GeneCross(
      parentA,
      parentB,
      List<String>.unmodifiable(traits),
    );
    applyConfig(_withGenes(buildConfig(levels)));
    onChanged?.call();
    return true;
  }

  GameConfig _withGenes(GameConfig base) => base.copyWith(
    satisfactionGain:
        base.satisfactionGain * (1 + 0.1 * geneStrength('marmorierung')),
    wearPerFullCut:
        base.wearPerFullCut /
        (1 +
            0.2 * geneStrength('doppelmuskel') +
            0.1 * geneStrength('vielfrass')),
    minDone: base.minDone * (1 - 0.05 * geneStrength('saftdruesen')),
    cutterRawChance:
        base.cutterRawChance *
        (1 - 0.1 * geneStrength('saftdruesen')).clamp(0.0, 1.0),
    priceFactor: base.priceFactor * (1 + 0.25 * geneStrength('goldfett')),
    gateWalkSeconds:
        base.gateWalkSeconds *
        (1 - 0.15 * geneStrength('schnellwuchs')).clamp(0.1, 1.0),
    gateSpitsPerAnimal: base.gateSpitsPerAnimal + geneStrength('riesenwuchs'),
    farmInterval: base.farmInterval / math.pow(2, geneStrength('zeitraffer')),
  );

  void _syncGeneHerd() {
    herd.config = _baseHerdConfig.copyWith(
      growTime:
          _baseHerdConfig.growTime *
          (1 - 0.15 * geneStrength('schnellwuchs')).clamp(0.1, 1.0),
    );
    herd.loveChanceMultiplier = 1 + 0.5 * geneStrength('kuschelgen');
    herd.extraBirths =
        geneStrength('zwillinge') + 2 * geneStrength('drillinge');
  }

  int doener;
  int total;

  /// Kasse in Euro. Steigt, wenn ein Dürüm am Zähler verkauft wird.
  double money;

  /// Durch Schnitte verdiente Kundenzufriedenheit ab 0, ohne Obergrenze.
  /// Für Preis und Anzeige zählt [effectiveSatisfaction].
  double satisfaction;

  /// Zufriedenheit inklusive Upgrade-Bonus.
  double get effectiveSatisfaction => math.max(
    0.0,
    satisfaction +
        config.satisfactionBonus +
        15 * geneStrength('saftdruesen') -
        (farmQualityAvailable
            ? _farmQualityPenalty
            : config.animalTier * animalSatisfaction +
                  15 * geneStrength('saftdruesen') +
                  _farmQualityPenalty),
  );

  /// Restfleisch am Spieß: 1 = voll, 0 = leer. Jeder Schnitt nutzt ihn ab.
  double meatLeft;

  /// Hinterer Spieß für den Gerät (nur sichtbar und aktiv, wenn gekauft).
  final CutterSpit cutterSpit;

  static const _minSpitSeconds = 0.5;
  double _shownMeat = 0, _shownWearPerSecond = 0;
  bool _replacementPending = false;

  double get shownMeatScale => _shownMeat <= 0 ? 0 : 0.3 + 0.7 * _shownMeat;

  void _startSpitVisual(double fill) {
    _shownMeat = fill;
    _shownWearPerSecond = fill / _minSpitSeconds;
    _replacementPending = false;
  }

  void _refillSpit() {
    meatLeft = 1;
    done.fillRange(0, done.length, 1);
    if (_shownMeat <= 0) {
      _startSpitVisual(1);
    } else {
      // Mehrere Nachkäufe während einer Animation nie hintereinander abspielen.
      _replacementPending = true;
    }
  }

  void _updateSpitVisual(double dt) {
    final target = _replacementPending ? 0.0 : meatLeft;
    _shownMeat = math.max(target, _shownMeat - dt * _shownWearPerSecond);
    if (_replacementPending && _shownMeat <= 0) {
      _startSpitVisual(spitEmpty ? 0 : 1);
    }
  }

  /// Fertige Dürüm auf der Theke. Kunden kaufen sie nacheinander,
  /// je zufriedener, desto schneller (siehe [saleIntervalNow]).
  int stock;

  /// Fortschritt bis zum nächsten Verkauf in Sekunden.
  double saleProgress = 0;

  /// Die Tiere auf der Farm: sie laufen herum, stoßen zusammen und bekommen
  /// Nachwuchs (siehe `farm/herd.dart`).
  late final Herd herd;

  /// Tierbestand; oberhalb des Zeichenlimits läuft die Produktion aggregiert.
  int get farmAnimals => _farmPopulation;
  static const _drawnHerdLimit = 24;
  late int _farmPopulation;

  /// Fertige Farmspieße, die auf einen Truck warten.
  late int farmWarehouse;
  late double truckProgress;
  bool _farmMeatActive = false;
  bool _cutterFarmMeatActive = false;
  bool _farmSupplyLost = false;
  bool _farmSupplyWasActive = false;
  double _farmQualityPenalty = 0;

  bool get farmMeatActive => _farmMeatActive;
  bool get cutterFarmMeatActive => _cutterFarmMeatActive;
  bool get farmSupplyLost => _farmSupplyLost;
  double get farmQualityPenalty => _farmQualityPenalty;

  bool get farmQualityAvailable =>
      spits > 0 ||
      (_farmMeatActive && !spitEmpty) ||
      (_cutterFarmMeatActive && !cutterSpit.empty);

  void _syncFarmQuality() {
    if (config.animalTier == 0) return;
    if (!farmQualityAvailable && _farmSupplyWasActive) {
      _farmSupplyLost = true;
    } else if (farmQualityAvailable && _farmSupplyLost) {
      // Wiederhergestellte Versorgung stellt den Fleischbonus wieder her,
      // kostet aber dauerhaft 10 % der zuvor erreichten Zufriedenheit.
      final restored =
          satisfaction +
          config.satisfactionBonus +
          15 * geneStrength('saftdruesen') -
          _farmQualityPenalty;
      _farmQualityPenalty += math.max(0.0, restored) * 0.1;
      _farmSupplyLost = false;
    }
    _farmSupplyWasActive = farmQualityAvailable;
  }

  /// Fortschritt bis zum nächsten Tier, das ins Tor läuft, in Sekunden.
  double farmTimer;

  /// Das Tor auf der Wiese: Tiere laufen hinein, Spieße kommen heraus.
  final FarmGate gate = FarmGate();

  /// Übergang bis zu den Geburten: Zeit bis zum nächsten neuen Tier.
  double farmArrivalTimer = 0;

  /// Gekaufte Filialen der Restaurantkarte: Standort-ID → Sekunden im Besitz.
  final Map<String, double> restaurants;

  /// Noch nicht ausgezahlter Filialgewinn (wird je
  /// [branchPayoutInterval] in die Kasse gebucht).
  double _branchPending = 0;
  double _branchTimer = 0;

  /// Eingesammelte Dönerspieße auf Lager. Ersetzen einen leeren Spieß gratis.
  int spits;

  /// Ist der Spieß leer? Dann muss ein neuer gekauft werden.
  bool get spitEmpty => meatLeft <= 0;

  /// Radius-Faktor: Der Spieß wird mit jedem Schnitt dünner.
  double get meatScale => spitEmpty ? 0 : 0.3 + 0.7 * meatLeft;

  /// Radius des Fleisches auf Höhe y, abhängig vom Restfleisch.
  double spitRadiusAt(double y) => layout!.radiusAt(y) * meatScale;

  /// Wert, den der Zähler gerade zeigt (springt erst hoch, wenn der Dürüm ankommt).
  int shownDoener = 0;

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

  /// Höhe des Fleischhaufens in der Schale, je Abschnitt.
  final Float32List pile = Float32List(_pileBuckets);
  static const _pileBuckets = 14;

  int _strokeCount = 0;
  final List<FloatText> floats = [];

  void _showFloat(FloatText message) {
    if (floats.length >= 3) {
      if (message.isSale) return;
      floats.removeAt(0);
    }
    floats.add(message);
  }

  final List<Flyer> flyers = [];
  final List<TrailPoint> trail = [];

  /// Abdunkeln durch die flackernde Neonröhre (Restdauer in s).
  double flicker = 0;

  /// Wird nach jedem gültigen Schnitt aufgerufen (zum Speichern).
  void Function()? onScored;

  /// Finalized raw penalty or scored portion, never knife contact alone.
  void Function(PortionOutcome)? onPortionOutcome;

  /// Wird aufgerufen, wenn sich Speicherwürdiges ändert (Geld, Spieß, ...).
  void Function()? onChanged;

  /// Wird aufgerufen, wenn ein Kunde einen Dürüm kauft.
  void Function()? onSold;

  /// Wird aufgerufen, wenn ein Dürüm am Zähler ankommt.
  void Function()? onFlyerArrived;

  ShavingContact shavingContact = ShavingContact.none;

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
    cutterSpit.build(cols, rows, rng);
  }

  /// Neue Werte übernehmen (z. B. nach einem Upgrade-Kauf).
  void applyConfig(GameConfig c) {
    final rebuild = c.cols != config.cols || c.rows != config.rows;
    if (c.cutterInterval != config.cutterInterval &&
        config.cutterInterval > 0) {
      cutterTimer = cutterTimer / config.cutterInterval * c.cutterInterval;
    }
    final farmBought = c.farmOwned && !config.farmOwned;
    config = c;
    _syncGeneHerd();
    if (rebuild) _buildGrid();
    _syncFarm(farmBought: farmBought);
  }

  // ---------- Automatischer Dönerschneider (Der Gerät) ----------

  /// Fortschritt bis zum nächsten automatischen Schnitt in Sekunden.
  double cutterTimer = 0;

  /// Position im Fahrzyklus: 0 oben, 0,5 unten, 1 wieder oben.
  double cutterMotionPhase = 0;
  double _cutterFeedbackAt = 0;
  Flyer? _cutterFlyer;
  bool _cutterReducedMotion = false;
  final _cutterShavings = <int, double>{};

  /// Shared photographic blade geometry, also used to select the cut cells.
  ({
    double top,
    double bottom,
    double railX,
    double radius,
    Offset centre,
    Offset contact,
  })
  cutterPose({bool? reduceMotion, double? phase}) {
    final g = cutterLayout!;
    final height = g.bot - g.top;
    final top = g.top + height * .1;
    final bottom = g.bot - height * .1;
    final motionPhase = (reduceMotion ?? _cutterReducedMotion)
        ? 0.0
        : phase ?? cutterMotionPhase;
    final y = top + (bottom - top) * (1 - math.cos(motionPhase * tau)) / 2;
    final railX = g.cutterRailX;
    final radius = (height * .065).clamp(12.0, 25.0);
    final edge = cutterSpit.shownMeatScale == 0
        ? railX + radius * 2
        : g.cx - g.radiusAt(y) * cutterSpit.shownMeatScale * .87;
    final centre = Offset(edge - radius, y);
    return (
      top: top,
      bottom: bottom,
      railX: railX,
      radius: radius,
      centre: centre,
      contact: Offset(edge, y),
    );
  }

  List<int> _cutterCells({double? phase, double? rotation}) {
    final g = cutterLayout;
    final pose = g == null ? null : cutterPose(phase: phase);
    final surfaceRotation = rotation ?? cutterSpit.rot;
    final row = g == null
        ? rows ~/ 2
        : ((pose!.contact.dy - g.top) / (g.bot - g.top) * rows).floor();
    final halfRows = g == null
        ? 1
        : math.max(
            1,
            ((pose!.radius + g.rt * cutterSpit.shownMeatScale * g.t) /
                    (g.bot - g.top) *
                    rows)
                .ceil(),
          );
    final col = ((math.asin(-.87) - surfaceRotation) / tau * cols).floor();
    if (g != null) {
      final cells = <int>[];
      for (var c = 0; c < cols; c++) {
        final angle = surfaceRotation + c * tau / cols;
        final cosine = math.cos(angle);
        if (cosine <= 0) continue;
        final sine = math.sin(angle);
        for (
          var r = math.max(0, row - halfRows);
          r <= math.min(rows - 1, row + halfRows);
          r++
        ) {
          final rowY = g.rowY(r, rows);
          final radius = g.radiusAt(rowY) * cutterSpit.shownMeatScale;
          final y = rowY + radius * g.t * cosine;
          final x = g.cx + radius * sine;
          final dx = x - pose!.centre.dx, dy = y - pose.centre.dy;
          if (dx * dx + dy * dy <= pose.radius * pose.radius) {
            cells.add(c * rows + r);
          }
        }
      }
      if (cells.isNotEmpty) return cells;
    }
    return [
      for (var offset = -1; offset <= 1; offset++)
        for (
          var r = math.max(0, row - halfRows);
          r <= math.min(rows - 1, row + halfRows);
          r++
        )
          ((col + offset) % cols) * rows + r,
    ];
  }

  /// Lage des hinteren Spießes für den aktuellen Bildschirm.
  ShopLayout? get cutterLayout => layout?.backSpit;

  /// Ergebnis eines automatischen Schnitts.
  CutResult? lastCutterResult;

  /// Wird nach jedem automatischen Schnitt aufgerufen.
  void Function(CutResult result)? onCutterCut;

  /// Bei niedrigem Tempo folgt die Bewegung den Schnitten. Danach steigt
  /// sie langsamer und erreicht bei 200 Schnitten/s maximal 30 Zyklen/s.
  double get cutterMotionRate {
    final rate = config.cutterCutsPerSecond;
    return rate <= 1 ? rate : 1 + 29 * ((rate - 1) / 199).clamp(0.0, 1.0);
  }

  ({double rawChance, double cookedMean}) _cutterDoneness(
    Iterable<double> samples,
  ) {
    var cooked = 0;
    var sum = 0.0;
    for (final d in samples) {
      if (d >= config.minDone) {
        cooked++;
        sum += d;
      }
    }
    final rawShare = 1 - cooked / samples.length;
    return (
      rawChance: rawShare + rawShare * (1 - rawShare) * config.cutterRawChance,
      cookedMean: cooked == 0 ? 0.0 : sum / cooked,
    );
  }

  /// Wahrscheinlichkeiten (zu wenig, normal, viel) für einen Wurf, wenn das
  /// Fleisch gar ist. Zu wenig liegt beim Wurf ganz unten, viel ganz oben.
  ({double short, double normal, double big}) cutterOdds() {
    final remaining = cutterSpit.meatLeft.clamp(0.0, 1.0);
    final short =
        (config.cutterShortChance +
                (1 - config.cutterShortChance) * (1 - remaining) * 0.5)
            .clamp(0.0, 1 - config.cutterMinNormal);
    final big = math.max(
      0.0,
      math.min(
        config.cutterBigChance * remaining,
        1 - short - config.cutterMinNormal,
      ),
    );
    return (short: short, normal: 1 - short - big, big: big);
  }

  void _updateCutter(double dt) {
    final interval = config.cutterInterval;
    if (!config.cutterOwned || cutterSpit.empty || interval <= 0) {
      cutterTimer = 0;
      cutterMotionPhase = 0;
      _cutterShavings.clear();
      return;
    }
    final previousPhase = cutterMotionPhase;
    final travel = dt * cutterMotionRate;
    cutterMotionPhase = (previousPhase + travel) % 1;
    if (layout != null && dt > 0) {
      // Sample at sub-cell spacing, including turnarounds and phase wrap. This
      // prevents fast strokes from skipping the meat between rendered frames.
      final steps = math.max(
        1,
        math
            .max(
              _cutterReducedMotion ? 0 : travel * rows * 4,
              config.rotSpeed.abs() * dt / tau * cols * 2,
            )
            .ceil(),
      );
      for (var step = 0; step <= steps; step++) {
        final fraction = step / steps;
        for (final cell in _cutterCells(
          phase: previousPhase + travel * fraction,
          rotation: cutterSpit.rot - config.rotSpeed * dt * (1 - fraction),
        )) {
          // Preserve pre-shave quality once per cell for the eventual portion.
          _cutterShavings.putIfAbsent(cell, () => cutterSpit.done[cell]);
          cutterSpit.done[cell] = 0;
        }
      }
    }
    cutterTimer += dt;
    final tolerance = interval * 1e-9;
    if (cutterTimer + tolerance < interval) return;
    while (cutterTimer + tolerance >= interval && !cutterSpit.empty) {
      cutterTimer -= interval;
      final feedback = time >= _cutterFeedbackAt;
      if (feedback) _cutterFeedbackAt = time + 0.25;
      _autoCut(
        rng.nextDouble(),
        rng.nextDouble(),
        feedback,
        sampledDoneness: _cutterShavings.isEmpty
            ? null
            : _cutterDoneness(_cutterShavings.values),
      );
      _cutterShavings.clear();
    }
    cutterTimer = cutterSpit.empty ? 0 : math.max(0.0, cutterTimer);
    onChanged?.call();
  }

  /// Ein automatischer Schnitt. [rawRoll] und [sizeRoll] (0..1) sind für
  /// Tests, sonst wird gewürfelt.
  CutResult autoCut({double? rawRoll, double? sizeRoll}) {
    if (cutterSpit.empty) return CutResult.missed;
    final result = _autoCut(
      rawRoll ?? rng.nextDouble(),
      sizeRoll ?? rng.nextDouble(),
      true,
    );
    onChanged?.call();
    return result;
  }

  CutResult _autoCut(
    double rawRoll,
    double sizeRoll,
    bool feedback, {
    ({double rawChance, double cookedMean})? sampledDoneness,
  }) {
    final l = cutterLayout;
    final contact = l == null ? Offset.zero : cutterPose().contact;
    final x = contact.dx, y = contact.dy;
    final cells = _cutterCells();
    final doneness =
        sampledDoneness ??
        _cutterDoneness(cells.map((cell) => cutterSpit.done[cell]));
    CutResult result;
    PortionOutcome outcome;
    final odds = cutterOdds();
    final raw = doneness.rawChance >= 1 || rawRoll < doneness.rawChance;
    late final double portion;
    late final String text;
    late final Color color;
    if (raw) {
      portion = config.cutterNormalPortion;
      satisfaction = math.max(0.0, satisfaction - config.rawPenalty);
      text =
          '${FeedbackText.cutterRaw} +${math.max(1, config.cutterYield)} Dürüm';
      color = const Color(0xFFFF9A8A);
      result = CutResult.tooRaw;
      outcome = PortionOutcome.raw;
    } else {
      final big = odds.big > 0 && sizeRoll >= 1 - odds.big;
      portion = big ? config.cutterBigPortion : config.cutterNormalPortion;
      satisfaction = math.max(
        0.0,
        satisfaction + satisfactionChange(portion, doneness.cookedMean),
      );
      final n = math.max(1, config.cutterYield);
      text = FeedbackText.cutterResult(n, big: big);
      color = big ? const Color(0xFFB8F08F) : const Color(0xFFFFD38A);
      result = CutResult.scored;
      outcome = big ? PortionOutcome.extra : PortionOutcome.fresh;
    }
    final n = math.max(1, config.cutterYield);
    doener += n;
    total += n;
    if (l == null) {
      stock += n;
    } else if (_cutterFlyer case final pending?) {
      pending.amount += n;
    } else {
      final flyer = Flyer(x, l.trayY - 14, time, n);
      _cutterFlyer = flyer;
      flyers.add(flyer);
    }
    final spit = cutterSpit;
    spit.meatLeft = math.max(
      0.0,
      spit.meatLeft - config.wearPerFullCut * config.cutterWearFactor * portion,
    );
    for (final cell in cells) {
      spit.done[cell] = 0;
    }
    if (feedback) _showFloat(FloatText(text, x, y, color));
    lastCutterResult = result;
    onPortionOutcome?.call(outcome);
    onCutterCut?.call(result);
    return result;
  }

  // ---------- Einkäufer ----------

  void _updateBuyer() {
    if (!config.autoRestock) return;
    // Erst der Hauptspieß, dann der Spieß des Geräts.
    if (spitEmpty) {
      var restocked = useStoredSpit();
      if (!restocked && money >= config.newSpitCost) {
        buyNewSpit();
        restocked = true;
      }
      if (restocked) {
        final l = layout;
        _showFloat(
          FloatText(
            FeedbackText.restocked,
            l?.cx ?? 0,
            l?.top ?? 0,
            const Color(0xFFB8F08F),
          ),
        );
      }
    }
    if (config.cutterOwned && cutterSpit.empty) {
      var restocked = useStoredCutterSpit();
      if (!restocked && money >= config.newSpitCost) {
        buyCutterSpit();
        restocked = true;
      }
      if (restocked) {
        final l = cutterLayout;
        _showFloat(
          FloatText(
            FeedbackText.restocked,
            l?.cx ?? 0,
            l?.top ?? 0,
            const Color(0xFFB8F08F),
          ),
        );
      }
    }
  }

  // ---------- Spieß des Geräts ----------

  /// Braucht der Gerät einen neuen Spieß?
  bool get cutterSpitEmpty => config.cutterOwned && cutterSpit.empty;

  /// Leeren Spieß des Geräts durch einen Spieß vom Lager ersetzen.
  bool useStoredCutterSpit() {
    if (spits <= 0 || !cutterSpit.empty) return false;
    spits--;
    cutterSpit.refill();
    _cutterShavings.clear();
    _cutterFarmMeatActive = true;
    _syncFarmQuality();
    onChanged?.call();
    return true;
  }

  /// Neuen Spieß für den Gerät kaufen. Wie beim Hauptspieß geht bei zu
  /// wenig Geld die ganze Kasse drauf.
  void buyCutterSpit() {
    money = math.max(0.0, money - config.newSpitCost);
    cutterSpit.refill();
    _cutterShavings.clear();
    _cutterFarmMeatActive = false;
    _syncFarmQuality();
    onChanged?.call();
  }

  // ---------- Farm ----------

  /// Tierzahl an die Farm anpassen: beim Kauf die Startherde, danach nie
  /// mehr als die Kapazität.
  void _syncFarm({bool farmBought = false}) {
    herd.capacity = config.farmOwned
        ? math.min(config.farmAnimalCapacity, _drawnHerdLimit)
        : 0;
    if (!config.farmOwned) {
      herd.clear();
      _farmPopulation = 0;
      farmTimer = 0;
      farmWarehouse = 0;
      gate.clear();
      return;
    }
    if (farmBought && _farmPopulation <= 0) {
      _farmPopulation = config.farmStartAnimals;
    }
    _farmPopulation = math.min(_farmPopulation, config.farmAnimalCapacity);
    herd.setCount(math.min(_farmPopulation, _drawnHerdLimit));
  }

  /// Freie Plätze für neue Tiere.
  int get farmFreeSlots => math.max(0, config.farmAnimalCapacity - farmAnimals);

  /// Neue Tiere auf die Farm setzen (z. B. Geburten). Gibt zurück, wie
  /// viele Platz hatten.
  int addFarmAnimals(int n) {
    if (!config.farmOwned || n <= 0) return 0;
    final added = math.min(n, farmFreeSlots);
    _farmPopulation += added;
    herd.setCount(math.min(_farmPopulation, _drawnHerdLimit));
    if (added > 0) onChanged?.call();
    return added;
  }

  /// Tiere von der Farm nehmen (z. B. wenn sie ins Tor laufen). Gibt
  /// zurück, wie viele es wirklich waren.
  int removeFarmAnimals(int n) {
    if (n <= 0) return 0;
    final removed = math.min(n, _farmPopulation);
    _farmPopulation -= removed;
    herd.setCount(math.min(_farmPopulation, _drawnHerdLimit));
    if (removed > 0) onChanged?.call();
    return removed;
  }

  /// So viele Sekunden braucht die Farm mit der aktuellen Herde, bis ein
  /// Tier ins Tor läuft. Unendlich ohne Tiere.
  double get farmSpitInterval => farmAnimals <= 0
      ? double.infinity
      : math.max(
          1e-9,
          config.farmInterval * config.farmBaseAnimals / farmAnimals,
        );

  void _updateFarm(double dt) {
    if (!config.farmOwned) return;
    // Die Herde läuft herum, stößt zusammen und bekommt Nachwuchs.
    herd.capacity = math.min(config.farmAnimalCapacity, _drawnHerdLimit);
    final born = herd.births;
    herd.update(dt);
    if (herd.births != born) {
      _farmPopulation += herd.births - born;
      onChanged?.call();
    }
    if (_farmPopulation >= _drawnHerdLimit && farmFreeSlots > 0) {
      // Große Herden wachsen rechnerisch: nur die ersten 24 Tiere laufen
      // sichtbar herum, unabhängig von Zahl der Ausbaustufen.
      _virtualBirths += dt * _farmPopulation / herd.config.growTime;
      final grown = math.min(_virtualBirths.floor(), farmFreeSlots);
      _virtualBirths -= grown;
      _farmPopulation += grown;
      if (grown > 0) onChanged?.call();
    }
    // Zu wenige Tiere, um sich zu vermehren: ab und zu kommt eins dazu.
    final arrival = config.farmAnimalArrivalInterval;
    if (arrival > 0 &&
        farmFreeSlots > 0 &&
        farmAnimals < config.farmStartAnimals) {
      farmArrivalTimer += dt;
      if (farmArrivalTimer >= arrival) {
        farmArrivalTimer -= arrival;
        addFarmAnimals(1);
      }
    } else {
      farmArrivalTimer = 0;
    }
    // Nach einiger Zeit läuft ein Tier ins Tor, wenn am Ausgang noch Platz
    // ist. Sonst wartet es, bis man Spieße einsammelt.
    final interval = farmSpitInterval;
    if (!interval.isInfinite &&
        config.truckLevel > 0 &&
        farmAnimals >= _drawnHerdLimit) {
      farmTimer += dt;
      final produced = math.min(
        math.max(0, farmAnimals - config.farmStartAnimals),
        (farmTimer / interval).floor(),
      );
      if (produced > 0) {
        farmTimer -= produced * interval;
        farmWarehouse += produced * config.gateSpitsPerAnimal;
        // Bei industriellen Farmen wächst Nachwuchs aggregiert nach. Ohne
        // freie Plätze (oder Zuchttiere) kann die Produktion nicht steigen.
        _farmPopulation -= produced;
        _virtualBirths += produced;
        final grown = math.min(_virtualBirths.floor(), farmFreeSlots);
        _virtualBirths -= grown;
        _farmPopulation += grown;
        herd.setCount(math.min(_farmPopulation, _drawnHerdLimit));
        onChanged?.call();
      }
      farmTimer = math.min(farmTimer, interval);
    } else if (!interval.isInfinite) {
      farmTimer = math.min(interval, farmTimer + dt);
      // Die letzten farmStartAnimals Tiere bleiben als Zuchttiere da.
      if (farmTimer >= interval - 1e-9 &&
          gate.hasRoom(config) &&
          farmAnimals > config.farmStartAnimals) {
        final a = herd.takeAnimal();
        if (a != null) {
          _farmPopulation--;
          farmTimer = 0;
          onChanged?.call();
          // Das Tier läuft von seinem Platz im Gehege los.
          gate.send(
            fromX: penLeftFraction + penWidthFraction * a.x / herd.aspect,
            fromY: 0,
          );
        }
      }
    }
    final before = gate.output.length;
    gate.update(dt, config);
    if ((config.truckLevel > 0 || geneStrength('herdentrieb') > 0) &&
        gate.output.isNotEmpty) {
      final collected = gate.takeAll();
      if (config.truckLevel > 0) {
        farmWarehouse += collected;
      } else {
        spits += collected;
        _syncFarmQuality();
      }
      onChanged?.call();
    }
    // Ein neuer Spieß am Tor: Farm-Knopf leuchtet, Spielstand speichern.
    if (gate.output.length > before) onChanged?.call();
    _updateTrucks(dt);
  }

  double _virtualBirths = 0;
  double _truckSaveTimer = 0;

  void _updateTrucks(double dt) {
    if (config.truckLevel == 0 || dt <= 0) return;
    final cost = config.truckCostPerSecond * dt;
    if (money < cost) {
      final hadMoney = money > 0;
      money = 0;
      truckProgress = 0;
      if (hadMoney) onChanged?.call();
      return;
    }
    money -= cost;
    _truckSaveTimer += dt;
    if (_truckSaveTimer >= 1) {
      _truckSaveTimer = 0;
      onChanged?.call();
    }
    truckProgress += dt * config.truckSpitsPerSecond;
    final slots = truckProgress.floor();
    final delivered = math.min(farmWarehouse, slots);
    truckProgress -= slots;
    if (delivered > 0) {
      farmWarehouse -= delivered;
      spits += delivered;
      _syncFarmQuality();
      onChanged?.call();
    }
  }

  /// Fortschritt zum nächsten Tier fürs Tor (0..1), 0 ohne Tiere.
  double get farmProgress {
    final interval = farmSpitInterval;
    if (interval.isInfinite) return 0;
    return (farmTimer / interval).clamp(0.0, 1.0);
  }

  /// Wartet die Farm, weil der Ausgang am Tor voll ist?
  bool get farmWaiting =>
      config.truckLevel == 0 &&
      farmAnimals > 0 &&
      farmProgress >= 1 - 1e-9 &&
      !gate.hasRoom(config);

  /// Liegen am Tor Spieße zum Einsammeln?
  bool get gateHasSpits => gate.output.isNotEmpty;

  /// Spieß [id] am Ausgang des Tors einsammeln. Gibt die Anzahl zurück.
  int collectGateSpit(int id) {
    final n = gate.take(id);
    if (n <= 0) return 0;
    spits += n;
    _syncFarmQuality();
    onChanged?.call();
    return n;
  }

  /// Alle Spieße am Tor einsammeln.
  int collectAllGateSpits() {
    final n = gate.takeAll();
    if (n <= 0) return 0;
    spits += n;
    _syncFarmQuality();
    onChanged?.call();
    return n;
  }

  /// Leeren Spieß durch einen Spieß vom Lager ersetzen.
  bool useStoredSpit() {
    if (spits <= 0 || !spitEmpty) return false;
    spits--;
    _refillSpit();
    _farmMeatActive = true;
    _syncFarmQuality();
    onChanged?.call();
    return true;
  }

  // ---------- Restaurant-Kette ----------

  bool ownsSite(String id) => restaurants.containsKey(id);

  /// Gewinn pro Sekunde der Filiale [site] gerade jetzt.
  double siteIncome(RestaurantSite site, {double? age}) => site.incomeAt(
    age ?? restaurants[site.id] ?? 0,
    incomeFactor: config.branchIncomeFactor,
    rampFactor: config.branchRampFactor,
  );

  /// Summe aller Filialen in Euro pro Sekunde (kann negativ sein).
  double get branchIncome {
    var sum = 0.0;
    for (final e in restaurants.entries) {
      final site = siteById(e.key);
      if (site != null) sum += siteIncome(site, age: e.value);
    }
    return sum;
  }

  bool canBuySite(RestaurantSite site) =>
      config.chainOwned && !ownsSite(site.id) && money >= site.cost;

  /// Filiale kaufen. Gibt false zurück, wenn das nicht geht.
  bool buySite(String id) {
    final site = siteById(id);
    if (site == null || !canBuySite(site)) return false;
    money -= site.cost;
    restaurants[id] = 0;
    onChanged?.call();
    return true;
  }

  void _updateBranches(double dt) {
    if (restaurants.isEmpty || !config.chainOwned) return;
    for (final id in restaurants.keys.toList()) {
      final site = siteById(id)!;
      final age = restaurants[id]!;
      // Mittelwert über den Schritt, damit die Anlaufkurve exakt aufgeht.
      _branchPending +=
          (siteIncome(site, age: age) + siteIncome(site, age: age + dt)) /
          2 *
          dt;
      restaurants[id] = age + dt;
    }
    _branchTimer += dt;
    if (_branchTimer < branchPayoutInterval) return;
    _branchTimer = 0;
    // Verluste können die Kasse leeren, aber nie ins Minus drücken.
    money = math.max(0.0, money + _branchPending);
    _branchPending = 0;
    onChanged?.call();
  }

  void reset() {
    shavingContact = ShavingContact.none;
    doener = 0;
    total = 0;
    money = 0;
    satisfaction = 0;
    meatLeft = 1;
    _startSpitVisual(1);
    stock = 0;
    saleProgress = 0;
    _stroke = null;
    trail.clear();
    shownDoener = 0;
    done.fillRange(0, done.length, 1);
    flyers.clear();
    shavings.clear();
    pile.fillRange(0, pile.length, 0);
    levels.clear();
    researchedTraits.clear();
    activeCross = null;
    restaurants.clear();
    _branchPending = 0;
    _branchTimer = 0;
    farmTimer = 0;
    farmWarehouse = 0;
    truckProgress = 0;
    _virtualBirths = 0;
    _truckSaveTimer = 0;
    _farmPopulation = 0;
    _farmMeatActive = false;
    _cutterFarmMeatActive = false;
    _farmSupplyLost = false;
    _farmSupplyWasActive = false;
    _farmQualityPenalty = 0;
    gate.clear();
    herd.clear();
    farmArrivalTimer = 0;
    spits = 0;
    cutterSpit.reset();
    cutterTimer = 0;
    cutterMotionPhase = 0;
    _cutterFeedbackAt = 0;
    _cutterShavings.clear();
    _cutterFlyer = null;
    applyConfig(buildConfig(levels));
  }

  // ---------- Zeit ----------

  void update(double dt, {bool reduceMotion = false}) {
    _cutterReducedMotion = reduceMotion;
    time += dt;
    rot = (rot + config.rotSpeed * dt) % tau;
    cook(dt);
    if (config.cutterOwned) {
      cutterSpit.rot = (cutterSpit.rot + config.rotSpeed * dt) % tau;
      _cookGrid(cutterSpit.done, cutterSpit.rot, dt);
    }
    _updateEffects(dt);
    _updateSales(dt);
    _updateFarm(dt);
    _updateBranches(dt);
    _updateCutter(dt);
    _updateSpitVisual(dt);
    cutterSpit.updateVisual(dt);
    _updateBuyer();
    _syncFarmQuality();
    if (!reduceMotion) {
      if (flicker > 0) {
        flicker -= dt;
      } else if (config.renovation == 0 && rng.nextDouble() < 0.004) {
        flicker = 0.12;
      }
    } else {
      flicker = 0;
    }
  }

  /// Der Grill sitzt hinter dem Spieß: Segmente auf der Rückseite garen.
  void cook(double dt) => _cookGrid(done, rot, dt);

  void _cookGrid(Float32List done, double rot, double dt) {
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
        final f = flyers.removeAt(i);
        if (identical(f, _cutterFlyer)) _cutterFlyer = null;
        // Der Dürüm liegt jetzt auf der Theke und wartet auf einen Kunden.
        stock += f.amount;
        shownDoener = doener;
        onFlyerArrived?.call();
        onChanged?.call();
      }
    }
  }

  /// Kunden kaufen die fertigen Dürüm nacheinander.
  void _updateSales(double dt) {
    if (stock <= 0) {
      saleProgress = 0;
      return;
    }
    saleProgress += dt;
    final interval = saleIntervalNow();
    if (saleProgress < interval) return;
    saleProgress -= interval;
    stock--;
    final price = salePrice();
    money += price;
    final at = counterTarget ?? Offset(layout?.cx ?? 0, 40);
    _showFloat(
      FloatText(
        FeedbackText.sale(price),
        at.dx,
        at.dy + 70,
        const Color(0xFF9BE37A),
        isSale: true,
      ),
    );
    onSold?.call();
    onChanged?.call();
  }

  /// Sekunden zwischen zwei Verkäufen bei der aktuellen Zufriedenheit.
  double saleIntervalNow() =>
      config.saleInterval /
      (1 + effectiveSatisfaction * config.saleSpeedPerSatisfaction);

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
    if (l == null || spitEmpty) return null;
    final x = pt.dx, y = pt.dy;
    if (y < l.top || y > l.bot + l.rb * l.t) return null;
    final h = l.bot - l.top;
    var k = ((y - l.top) / h * rows).floor().clamp(0, rows - 1);
    final r = spitRadiusAt(l.rowY(k, rows) + 1);
    final dx = x - l.cx;
    if (dx.abs() > r * 0.98) return null;
    final ph = math.asin(dx / r);
    final yb = y - r * l.t * math.cos(ph);
    k = ((yb - l.top) / h * rows).floor().clamp(0, rows - 1);
    final j = (((ph - rot) % tau) / (tau / cols)).floor() % cols;
    return CellHit(j, k);
  }

  void startCut(Offset p) {
    shavingContact = ShavingContact.none;
    _stroke = _Stroke(p, ++_strokeCount);
    trail
      ..clear()
      ..add(TrailPoint(p, time));
  }

  void moveCut(Offset p) {
    shavingContact = ShavingContact.none;
    var s = _stroke;
    if (s == null) return;
    trail.add(TrailPoint(p, time));
    final dy = p.dy - s.last.dy;
    if (dy == 0) {
      s.last = Offset(p.dx, s.last.dy);
      return;
    }
    final dir = dy > 0 ? 1 : -1;
    if (s.dir != 0 && dir != s.dir) {
      // Kleines Zittern zurück zählt nicht als Richtungswechsel.
      if (dy.abs() < config.reverseThreshold) return;
      // Richtungswechsel: Der Schnitt ist fertig, ab dem Wendepunkt
      // beginnt ein neuer.
      final turn = s.last;
      endCut();
      s = _stroke = _Stroke(turn, ++_strokeCount);
    }
    s.dir = dir;
    // Nur die Abwärtsbewegung schneidet, mit dem goldenen Messer beide.
    if (dir > 0 || config.cutBothWays) {
      final steps = (dy.abs() / 3).ceil();
      var contact = ShavingContact.unchanged;
      for (var i = 1; i <= steps; i++) {
        final sample = _cutAt(Offset.lerp(s.last, p, i / steps)!, s);
        // Several pointer samples can hit the same mesh row. Do not mistake
        // those duplicates for a fresh raw cut and chop up a continuous rasp.
        if (sample != ShavingContact.unchanged) contact = sample;
      }
      shavingContact = contact;
    }
    s.last = p;
  }

  ShavingContact _cutAt(Offset p, _Stroke s) {
    final h = hit(p);
    if (h == null) return ShavingContact.none;
    // Die Messerkante ist nicht gerade: je Zeile mal etwas breiter, mal schmaler.
    // Gebrochene Breite: die äußere volle Spalte kommt nur mit der Chance
    // des Nachkommaanteils dazu.
    final full = config.cutHalfWidth.floor();
    final extraChance = config.cutHalfWidth - full;
    final reach = full + 1;
    var brownSum = 0.0, rawSum = 0.0;
    var brownCount = 0, rawCount = 0;
    for (var o = -reach; o <= reach; o++) {
      final j = (h.j + o) % cols;
      final id = j * rows + h.k;
      if (s.cells.containsKey(id)) continue;
      final edge =
          o.abs() > full &&
          !(extraChance > 0 &&
              o.abs() == reach &&
              rng.nextDouble() < extraChance);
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
    if (brownCount + rawCount == 0) return ShavingContact.unchanged;
    // Etwa jede zweite Zeile gibt einen Span, er löst sich genau am Messer.
    if (rng.nextDouble() < 0.6) {
      if (brownCount > 0) {
        _spawnShaving(p, brownSum / brownCount, math.min(brownCount, 4), s.id);
      }
      if (rawCount > 0) {
        _spawnShaving(p, rawSum / rawCount, math.min(rawCount, 4), s.id);
      }
    }
    return brownCount > 0 ? ShavingContact.crisp : ShavingContact.raw;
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
    shavingContact = ShavingContact.none;
    final s = _stroke;
    _stroke = null;
    if (s == null || s.cells.isEmpty) return CutResult.missed;
    // Raw cells contribute no meat, even when browned cells lift the average.
    final brownCells = s.cells.values
        .where((d) => d >= config.minDone)
        .toList();
    final brownPortion =
        brownCells.length / (rows * (config.cutHalfWidth * 2 + 1));
    final frac = s.rows.length / rows;
    final x = s.last.dx, y = s.last.dy;
    // Jeder Schnitt nutzt den Spieß ab, längere Schnitte mehr.
    meatLeft = math.max(0.0, meatLeft - config.wearPerFullCut * frac);
    if (frac < config.minCutFrac) {
      // Zu wenig Fleisch für einen Dürüm, der Kunde wartet umsonst.
      satisfaction = math.max(0.0, satisfaction - config.shortCutPenalty);
      _showFloat(
        FloatText(FeedbackText.tooShort, x, y, const Color(0xFFFFF1C9)),
      );
      onChanged?.call();
      return CutResult.tooShort;
    }
    if (brownPortion < config.minCutFrac) {
      // Insufficient browned meat never becomes stock, but still costs goodwill.
      final avg = s.cells.values.reduce((a, b) => a + b) / s.cells.length;
      final penalty =
          config.rawPenalty *
          (1 +
              (config.minDone - math.min(avg, config.minDone)) /
                  config.minDone);
      satisfaction = math.max(
        0.0,
        satisfaction + config.lengthBonus * (frac - 0.6) / 0.4 - penalty,
      );
      _showFloat(FloatText(FeedbackText.tooRaw, x, y, const Color(0xFFFF9A8A)));
      onPortionOutcome?.call(PortionOutcome.raw);
      onChanged?.call();
      return CutResult.tooRaw;
    }
    final avg = brownCells.reduce((a, b) => a + b) / brownCells.length;
    final portion = math.min(frac, brownPortion);
    satisfaction = math.max(
      0.0,
      satisfaction + satisfactionChange(portion, avg),
    );
    if (portion > 0.85) {
      _showFloat(FloatText(FeedbackText.bigCut, x, y, const Color(0xFFB8F08F)));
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
    flyers.add(Flyer(fx, fy, collectAt + collectDuration, config.yieldPerCut));
    _showFloat(
      FloatText(
        FeedbackText.portions(config.yieldPerCut),
        fx + 40,
        fy - 20,
        const Color(0xFFFFD38A),
      ),
    );
    onPortionOutcome?.call(
      portion > 0.85 ? PortionOutcome.extra : PortionOutcome.fresh,
    );
    onScored?.call();
    onChanged?.call();
    return CutResult.scored;
  }

  // ---------- Economy ----------

  /// Änderung der Kundenzufriedenheit für einen Dürüm.
  /// [frac]: Anteil der Spießhöhe, den der Schnitt abdeckt (Fleischmenge).
  /// [avg]: mittlerer Garzustand des geschnittenen Fleisches.
  double satisfactionChange(double frac, double avg) {
    // Volle Länge: +lengthBonus, Mindestlänge: leichter Abzug.
    var d = config.lengthBonus * (frac - 0.6) / 0.4;
    if (avg < config.minDone) {
      // Je roher, desto schlimmer (bis doppelter Abzug).
      d -= config.rawPenalty * (1 + (config.minDone - avg) / config.minDone);
    } else if (avg > 0.9) {
      d += config.wellDoneBonus;
    }
    // Upgrades können positive Effekte verstärken.
    final gain = farmQualityAvailable || config.animalTier == 0
        ? config.satisfactionGain
        : config.satisfactionGain /
              ((1 + animalGainPerLevel * config.animalTier) *
                  (1 + 0.1 * geneStrength('marmorierung')));
    return d > 0 ? d * gain : d;
  }

  /// Erlös für einen Dürüm. Hängt nur an der aktuellen Zufriedenheit und
  /// steigt mit ihr immer weiter: 0 → 3 €, 200 → 7,50 €.
  double salePrice() {
    final farmPriceFactor = farmQualityAvailable || config.animalTier == 0
        ? 1.0
        : (1 + animalPricePerLevel * config.animalTier) *
              (1 + 0.25 * geneStrength('goldfett'));
    final p =
        (config.basePrice +
            config.pricePerSatisfaction * effectiveSatisfaction) *
        config.priceFactor /
        farmPriceFactor;
    return (p * 100).roundToDouble() / 100;
  }

  // ---------- Upgrades ----------

  int levelOf(String id) => levels[id] ?? 0;

  /// Kann die nächste Stufe gekauft werden?
  bool canBuyUpgrade(Upgrade u) =>
      upgradeAvailable(u, levels) &&
      !u.isMaxed(levelOf(u.id)) &&
      money >= u.nextCost(levelOf(u.id));

  /// Nächste Stufe kaufen. Gibt false zurück, wenn das nicht geht.
  bool buyUpgrade(String id) {
    final u = upgradeById(id);
    if (u == null || !canBuyUpgrade(u)) return false;
    money -= u.nextCost(levelOf(id));
    levels[id] = levelOf(id) + 1;
    applyConfig(_withGenes(buildConfig(levels)));
    _syncFarmQuality();
    onChanged?.call();
    return true;
  }

  /// Neuen Spieß kaufen. Reicht das Geld nicht, geht die ganze Kasse drauf,
  /// damit man nie festhängt.
  void buyNewSpit() {
    money = math.max(0.0, money - config.newSpitCost);
    _refillSpit();
    _farmMeatActive = false;
    _syncFarmQuality();
    onChanged?.call();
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
