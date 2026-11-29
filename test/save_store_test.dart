import 'dart:convert';

import 'package:doenerklicker/game/save_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Only legacy owners skip the first-visit highlight', () {
    expect(SaveData.fromJson({}).farmVisited, isFalse);
    expect(
      SaveData.fromJson({
        'levels': {'farmland': 0},
      }).farmVisited,
      isFalse,
    );
    expect(
      SaveData.fromJson({
        'levels': {'farmland': 1},
      }).farmVisited,
      isTrue,
    );
    for (final visited in [false, true]) {
      final save = SaveData(
        levels: const {'farmland': 1},
        farmVisited: visited,
      );
      expect(SaveData.fromJson(save.toJson()).farmVisited, visited);
    }
  });

  test('All save fields round-trip through local storage', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SaveStore.open();
    const save = SaveData(
      doener: 7,
      total: 23,
      levels: {'farmland': 2, 'futureUpgrade': 4},
      money: 12.5,
      satisfaction: 140.5,
      meatLeft: 0.35,
      stock: 3,
      farmAnimals: 8,
      farmTimer: 9.5,
      farmVisited: true,
      spits: 6,
      playerName: 'Chef',
      classicSkin: true,
      restaurants: {'berlin': 42.5},
      mapVisited: true,
      gateSpits: 2,
      researchedTraits: ['marmorierung'],
      farmWarehouse: 3,
      truckProgress: 0.25,
      farmMeatActive: true,
      farmSupplyLost: true,
      farmQualityPenalty: 2.5,
    );

    await store.save(save);

    expect(store.load().toJson(), save.toJson());
    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString('duerum-proto')!), save.toJson());
  });

  test('Legacy saves migrate cash and default missing fields', () {
    final save = SaveData.fromJson({'doener': 4});

    expect(save.doener, 4);
    expect(save.money, 12);
    expect(save.playerName, isEmpty);
    expect(save.classicSkin, isFalse);
    expect(save.farmVisited, isFalse);
    expect(save.total, 0);
    expect(save.levels, isEmpty);
    expect(save.satisfaction, SaveData.startSatisfaction);
    expect(save.meatLeft, 1);
    expect(save.stock, 0);
    expect(save.farmAnimals, isNull);
    expect(save.farmTimer, 0);
    expect(save.gateSpits, 0);
    expect(save.restaurants, isEmpty);
    expect(save.researchedTraits, isEmpty);
    expect(save.spits, 0);
  });

  test('Skin defaults safely and round-trips both choices', () {
    for (final value in [null, 'classic', 1, false]) {
      expect(SaveData.fromJson({'classicSkin': value}).classicSkin, isFalse);
    }
    for (final classic in [false, true]) {
      final save = SaveData(classicSkin: classic);
      expect(SaveData.fromJson(save.toJson()).classicSkin, classic);
    }
  });

  test('Existing economy saves never turn unsold stock into cash', () {
    for (final money in [null, 0, 2.5]) {
      final save = SaveData.fromJson({'doener': 4, 'stock': 8, 'money': money});

      expect(save.money, money ?? 0);
      expect(save.stock, 8);
    }
  });

  test('Player names normalize without splitting grapheme clusters', () {
    // Each displayed character consists of a letter and a combining accent.
    const grapheme = 'e\u0301';
    final longName = List.filled(13, grapheme).join();
    final save = SaveData.fromJson({'playerName': '  $longName  '});

    expect(save.playerName, List.filled(12, grapheme).join());
    expect(SaveData.fromJson({'playerName': '  Chef  '}).playerName, 'Chef');
    for (final invalid in [null, 42, false]) {
      expect(SaveData.fromJson({'playerName': invalid}).playerName, isEmpty);
    }
  });

  test('Unknown valid upgrade levels survive loading and saving', () {
    final save = SaveData.fromJson({
      'levels': {
        'farmland': 1,
        'futureUpgrade': 7,
        'numericLevel': 2.9,
        'invalidLevel': '3',
        42: 1,
      },
      'farms': [1, 'invalid', 2.5, null],
      'futureField': {'ignored': true},
    });

    expect(save.levels, {'farmland': 1, 'futureUpgrade': 7, 'numericLevel': 2});
    expect(save.gateSpits, 0);
    expect(SaveData.fromJson(save.toJson()).levels, save.levels);
    expect(save.farmVisited, isTrue);
  });

  test('Remaining meat is clamped without capping satisfaction', () {
    expect(SaveData.fromJson({'meatLeft': -1}).meatLeft, 0);
    expect(SaveData.fromJson({'meatLeft': 2}).meatLeft, 1);
    expect(SaveData.fromJson({'satisfaction': 150}).satisfaction, 150);
  });

  test('Missing or corrupt local saves fall back to defaults', () async {
    for (final raw in [null, '{', '[]', 'null']) {
      SharedPreferences.setMockInitialValues({'duerum-proto': ?raw});
      final store = await SaveStore.open();

      expect(store.load().toJson(), const SaveData().toJson());
    }
  });

  test('Obsolete rear-skewer fields are ignored without compensation', () {
    const save = SaveData(
      meatLeft: .35,
      spits: 2,
      money: 12.5,
      farmMeatActive: false,
      levels: {'schneider': 1},
    );
    final loaded = SaveData.fromJson({
      ...save.toJson(),
      'cutterMeatLeft': .9,
      'cutterFarmMeatActive': true,
    });

    expect(loaded.toJson(), save.toJson());
    expect(loaded.toJson(), isNot(contains('cutterMeatLeft')));
    expect(loaded.toJson(), isNot(contains('cutterFarmMeatActive')));
    expect(
      SaveData.fromJson({
        'cutterMeatLeft': 'ignored unknown value',
        'cutterFarmMeatActive': {'ignored': true},
      }).toJson(),
      const SaveData().toJson(),
    );
  });

  test('Alte Farms werden zu Behausungen der einen Farm', () {
    final d = SaveData.fromJson({
      'levels': {'farmland': 1, 'farm': 3},
      'farms': [180, 12, 200, 0],
    });
    expect(d.levels['behausung'], 3);
    expect(d.levels.containsKey('farm'), isFalse);
    expect(d.gateSpits, 2);
    expect(d.farmAnimals, isNull);
  });

  test('Premium-Stufen werden zur Tierart der Farm', () {
    final save = SaveData.fromJson({
      'levels': {'farmland': 1, 'premium': 3},
    });
    expect(save.levels['tierart'], 3);
    expect(save.levels.containsKey('premium'), isFalse);
    expect(
      SaveData.fromJson({
        'levels': {'premium': 6},
      }).levels['tierart'],
      5,
    );
  });
}
