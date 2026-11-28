import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SaveData {
  const SaveData({this.doener = 0, this.total = 0, this.owned = const {}});

  final int doener;
  final int total;
  final Set<String> owned;

  Map<String, Object> toJson() => {
    'doener': doener,
    'total': total,
    'owned': owned.toList(),
  };

  factory SaveData.fromJson(Map<String, dynamic> j) => SaveData(
    doener: (j['doener'] as num?)?.toInt() ?? 0,
    total: (j['total'] as num?)?.toInt() ?? 0,
    owned: {...?(j['owned'] as List?)?.whereType<String>()},
  );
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
