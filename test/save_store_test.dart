import 'package:doenerklicker/game/save_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
