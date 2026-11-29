import 'dart:convert';
import 'dart:math' as math;

import 'package:characters/characters.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/genetics.dart';

class SaveData {
  const SaveData({
    this.doener = 0,
    this.total = 0,
    this.levels = const {},
    this.money = 0,
    this.satisfaction = startSatisfaction,
    this.meatLeft = 1,
    this.stock = 0,
    this.farmAnimals,
    this.farmTimer = 0,
    this.farmVisited = false,
    this.spits = 0,
    this.playerName = '',
    this.restaurants = const {},
    this.mapVisited = false,
    this.cutterMeatLeft = 1,
    this.gateSpits = 0,
    this.researchedTraits = const [],
    this.activeCross,
    this.farmWarehouse = 0,
    this.truckProgress = 0,
    this.farmMeatActive = false,
    this.cutterFarmMeatActive = false,
    this.farmSupplyLost = false,
    this.farmQualityPenalty = 0,
  });

  static const double startSatisfaction = 0;
  static const int maxPlayerNameLength = 12;

  static String normalizePlayerName(String value) =>
      value.trim().characters.take(maxPlayerNameLength).toString().trim();

  final String playerName;

  final int doener;
  final int total;

  /// Upgrade-Stufen je Upgrade-ID.
  final Map<String, int> levels;

  /// Kasse in Euro.
  final double money;

  /// Kundenzufriedenheit (offene Zahl ab 0).
  final double satisfaction;

  /// Restfleisch am Spieß 0..1.
  final double meatLeft;

  /// Fertige Dürüm auf der Theke, die noch auf Kunden warten.
  final int stock;

  /// Tiere auf der Farm. `null` = unbekannt (alter Spielstand), dann gibt
  /// es die Startherde.
  final int? farmAnimals;

  /// Fortschritt bis zum nächsten Spieß der Farm in Sekunden.
  final double farmTimer;

  final bool farmVisited;

  /// Eingesammelte Dönerspieße auf Lager.
  final int spits;

  /// Gekaufte Filialen: Standort-ID → Sekunden im Besitz.
  final Map<String, double> restaurants;

  /// Wurde die Restaurantkarte schon einmal geöffnet?
  final bool mapVisited;

  /// Restfleisch am hinteren Spieß des Geräts 0..1.
  final double cutterMeatLeft;

  /// Spieße am Tor (unterwegs, im Tor oder am Ausgang), noch nicht eingesammelt.
  final int gateSpits;

  /// Erforschte Genmerkmale und aktuell eingesetzte Zuchtlinie.
  final List<String> researchedTraits;
  final GeneCross? activeCross;
  final int farmWarehouse;
  final double truckProgress;
  final bool farmMeatActive, cutterFarmMeatActive, farmSupplyLost;
  final double farmQualityPenalty;

  Map<String, Object> toJson() => {
    'doener': doener,
    'total': total,
    'levels': levels,
    'money': money,
    'satisfaction': satisfaction,
    'meatLeft': meatLeft,
    'stock': stock,
    'farmAnimals': ?farmAnimals,
    'farmTimer': farmTimer,
    'farmVisited': farmVisited,
    'spits': spits,
    'playerName': playerName,
    'restaurants': restaurants,
    'mapVisited': mapVisited,
    'cutterMeatLeft': cutterMeatLeft,
    'gateSpits': gateSpits,
    'researchedTraits': researchedTraits,
    'activeCross': ?activeCross?.toJson(),
    'farmWarehouse': farmWarehouse,
    'truckProgress': truckProgress,
    'farmMeatActive': farmMeatActive,
    'cutterFarmMeatActive': cutterFarmMeatActive,
    'farmSupplyLost': farmSupplyLost,
    'farmQualityPenalty': farmQualityPenalty,
  };

  factory SaveData.fromJson(Map<String, dynamic> j) {
    final levels = {
      for (final e in ((j['levels'] as Map?) ?? const {}).entries)
        if (e.key is String && e.value is num)
          e.key as String: (e.value as num).toInt(),
    };
    // Früher gab es mehrere Farms („Weitere Farm“). Jede zusätzliche Farm
    // wird zu einer Ausbaustufe der Behausungen der einen Farm.
    final extraFarms = levels.remove('farm');
    if (extraFarms != null && extraFarms > (levels['behausung'] ?? 0)) {
      levels['behausung'] = extraFarms;
    }
    // Fertige Spieße der alten Farms (je 180 s einer) bleiben erhalten.
    final oldFarms = [
      for (final v in (j['farms'] as List?) ?? const [])
        if (v is num) v.toDouble(),
    ];
    final oldReady = oldFarms.where((v) => v >= 180).length;
    // „Premium Dönerfleisch“ wurde durch die Tierart der Farm ersetzt:
    // gekaufte Stufen bleiben erhalten.
    final premium = levels.remove('premium');
    if (premium != null && premium > (levels['tierart'] ?? 0)) {
      levels['tierart'] = premium.clamp(0, 5);
    }
    return SaveData(
      doener: (j['doener'] as num?)?.toInt() ?? 0,
      total: (j['total'] as num?)?.toInt() ?? 0,
      levels: levels,
      // Older saves never tracked visits; don't re-announce existing farmland.
      farmVisited: j['farmVisited'] as bool? ?? (levels['farmland'] ?? 0) > 0,
      // Only pre-economy saves lack money; unsold stock must not become cash.
      money: j.containsKey('money')
          ? (j['money'] as num?)?.toDouble() ?? 0
          : ((j['doener'] as num?)?.toInt() ?? 0) * 3.0,
      satisfaction:
          (j['satisfaction'] as num?)?.toDouble() ?? startSatisfaction,
      meatLeft: ((j['meatLeft'] as num?)?.toDouble() ?? 1).clamp(0.0, 1.0),
      stock: (j['stock'] as num?)?.toInt() ?? 0,
      farmAnimals: (j['farmAnimals'] as num?)?.toInt(),
      farmTimer: (j['farmTimer'] as num?)?.toDouble() ?? 0,
      spits: (j['spits'] as num?)?.toInt() ?? 0,
      playerName: normalizePlayerName(
        j['playerName'] is String ? j['playerName'] as String : '',
      ),
      restaurants: {
        for (final e in ((j['restaurants'] as Map?) ?? const {}).entries)
          if (e.key is String && e.value is num)
            e.key as String: (e.value as num).toDouble(),
      },
      mapVisited: j['mapVisited'] as bool? ?? (levels['franchise'] ?? 0) > 0,
      cutterMeatLeft: ((j['cutterMeatLeft'] as num?)?.toDouble() ?? 1).clamp(
        0.0,
        1.0,
      ),
      // Fertige Spieße der Farm von vor dem Tor liegen jetzt am Tor.
      gateSpits: math.max(
        0,
        ((j['gateSpits'] ?? j['farmSpits']) as num?)?.toInt() ?? oldReady,
      ),
      researchedTraits: [
        for (final id in (j['researchedTraits'] as List?) ?? const [])
          if (id is String && geneTraits.any((t) => t.id == id)) id,
      ],
      activeCross: GeneCross.fromJson(j['activeCross']),
      farmWarehouse: math.max(0, (j['farmWarehouse'] as num?)?.toInt() ?? 0),
      truckProgress: (j['truckProgress'] as num?)?.toDouble() ?? 0,
      farmMeatActive: j['farmMeatActive'] == true,
      cutterFarmMeatActive: j['cutterFarmMeatActive'] == true,
      farmSupplyLost: j['farmSupplyLost'] == true,
      farmQualityPenalty: (j['farmQualityPenalty'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Lokaler Spielstand (SharedPreferences, im Web localStorage).
class SaveStore {
  SaveStore(this._prefs);

  static const _key = 'duerum-proto';
  final SharedPreferences _prefs;

  static Future<SaveStore> open() async =>
      SaveStore(await SharedPreferences.getInstance());

  SaveData load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return const SaveData();
    try {
      return SaveData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const SaveData();
    }
  }

  Future<void> save(SaveData data) =>
      _prefs.setString(_key, jsonEncode(data.toJson()));
}
