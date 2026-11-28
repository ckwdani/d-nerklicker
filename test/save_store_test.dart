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

  test('Restfleisch am Spieß des Geräts wird gespeichert', () {
    expect(SaveData.fromJson({}).cutterMeatLeft, 1);
    expect(SaveData.fromJson({'cutterMeatLeft': 2}).cutterMeatLeft, 1);
    const save = SaveData(cutterMeatLeft: 0.4);
    expect(SaveData.fromJson(save.toJson()).cutterMeatLeft, 0.4);
  });
}
