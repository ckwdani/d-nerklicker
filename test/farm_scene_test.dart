import 'package:doenerklicker/game/config.dart';
import 'package:doenerklicker/game/farm/farm_layout.dart';
import 'package:doenerklicker/game/farm_view.dart';
import 'package:doenerklicker/game/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final size in const [Size(318, 400), Size(777, 512)]) {
    testWidgets('comic farm renders and collects from the left gate at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final game = GameState(
        config: baseConfig.copyWith(farmOwned: true),
        farmAnimals: 3,
      );
      game.gate.restore(1);
      final frame = ValueNotifier<int>(0);
      addTearDown(frame.dispose);
      var collected = -1;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FarmMeadow(
              game: game,
              frame: frame,
              onCollect: (id) => collected = id,
              insets: const EdgeInsets.fromLTRB(10, 80, 10, 12),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final scene = tester.getSize(find.byKey(const ValueKey('farm-scene')));
      final layout = FarmLayout(scene);
      expect(layout.gate.right, layout.pen.left);
      final spit = find.byKey(const ValueKey('gate-spit-0'));
      expect(spit, findsOneWidget);
      final sceneTop = tester.getTopLeft(
        find.byKey(const ValueKey('farm-scene')),
      );
      final target = tester.getCenter(spit);
      expect(target.dx, greaterThan(sceneTop.dx));
      expect(target.dx, lessThan(sceneTop.dx + scene.width));
      expect(target.dy, greaterThan(sceneTop.dy));
      expect(target.dy, lessThan(sceneTop.dy + scene.height));
      await tester.tap(spit);
      expect(collected, 0);
      expect(tester.takeException(), isNull);
    });
  }
}
