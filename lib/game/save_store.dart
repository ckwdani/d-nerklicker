import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SaveData {
  const SaveData({
    this.doener = 0,
    this.total = 0,
    this.levels = const {},
    this.money = 0,
    this.satisfaction = startSatisfaction,
    this.meatLeft = 1,
    this.stock = 0,
    this.farms = const [],
    this.farmVisited = false,
    this.spits = 0,
    this.restaurants = const {},
    this.mapVisited = false,
  });

  static const double startSatisfaction = 0;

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

  /// Fortschritt je Farm in Sekunden.
  final List<double> farms;
  final bool farmVisited;

  /// Eingesammelte Dönerspieße auf Lager.
  final int spits;

  /// Gekaufte Filialen: Standort-ID → Sekunden im Besitz.
  final Map<String, double> restaurants;

  /// Wurde die Restaurantkarte schon einmal geöffnet?
  final bool mapVisited;

  Map<String, Object> toJson() => {
    'doener': doener,
    'total': total,
    'levels': levels,
    'money': money,
    'satisfaction': satisfaction,
    'meatLeft': meatLeft,
    'stock': stock,
    'farms': farms,
    'farmVisited': farmVisited,
    'spits': spits,
    'restaurants': restaurants,
    'mapVisited': mapVisited,
  };

  factory SaveData.fromJson(Map<String, dynamic> j) {
    final levels = {
      for (final e in ((j['levels'] as Map?) ?? const {}).entries)
        if (e.key is String && e.value is num)
          e.key as String: (e.value as num).toInt(),
    };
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
      farms: [
        for (final v in (j['farms'] as List?) ?? const [])
          if (v is num) v.toDouble(),
      ],
      spits: (j['spits'] as num?)?.toInt() ?? 0,
      restaurants: {
        for (final e in ((j['restaurants'] as Map?) ?? const {}).entries)
          if (e.key is String && e.value is num)
            e.key as String: (e.value as num).toDouble(),
      },
      mapVisited: j['mapVisited'] as bool? ?? (levels['franchise'] ?? 0) > 0,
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
