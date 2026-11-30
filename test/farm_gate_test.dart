import 'package:doenerklicker/game/config/game_config.dart';
import 'package:doenerklicker/game/farm_gate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reserved walkers consume capacity until they reach the door', () {
    const config = GameConfig(gateOutputCapacity: 2, gateProcessSeconds: 1);
    final gate = FarmGate();
    gate.reserve();
    gate.reserve();
    expect(gate.reserved, 2);
    expect(gate.hasRoom(config), isFalse);
    gate.enter(config);
    expect(gate.reserved, 1);
    expect(gate.pending(config), 2);
    gate.update(1, config);
    expect(gate.output, hasLength(1));
    expect(gate.pending(config), 2);
    expect(gate.take(gate.output.single.id), 1);
    expect(gate.hasRoom(config), isTrue);
  });

  test('restore keeps all pending spits collectible', () {
    const config = GameConfig(gateSpitsPerAnimal: 2);
    final gate = FarmGate()..reserve();
    gate.enter(config);
    gate.restore(gate.pending(config));
    expect(gate.reserved, 0);
    expect(gate.inside, isEmpty);
    expect(gate.output, hasLength(2));
    expect(gate.takeAll(), 2);
  });
}
