import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../strings/farm.dart';
import 'farm/farm_layout.dart';
import 'farm/farm_scene.dart';
import 'farm/herd_view.dart';
import 'farm_gate_view.dart';
import 'game_state.dart';

/// Comic farm scene with a farmhouse, stable, pen and attached left gate.
class FarmMeadow extends StatelessWidget {
  const FarmMeadow({
    super.key,
    required this.game,
    required this.frame,
    required this.onCollect,
    this.insets = EdgeInsets.zero,
  });

  final GameState game;
  final ValueListenable<int> frame;
  final void Function(int spitId) onCollect;

  /// Keep the scene clear of the surrounding HUD and upgrade controls.
  final EdgeInsets insets;

  static int get maxStage => FarmText.industryStageNames.length - 1;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: frame,
    builder: (context, _, _) {
      final config = game.config;
      final stage = config.farmIndustryStage.clamp(0, maxStage);
      final waiting = game.farmWaiting;
      final next = game.farmNextAnimalIn;
      return Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                key: ValueKey('farm-meadow-$stage'),
                painter: ComicMeadowPainter(stage),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: insets,
              child: Column(
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _chip(
                        FarmText.stageName(stage),
                        const Color(0xFF2B1B14),
                        const Color(0xFFB8F08F),
                      ),
                      _chip(
                        FarmText.animals(
                          game.farmAnimals,
                          config.farmAnimalCapacity,
                        ),
                        const Color(0xFF2B1B14),
                        const Color(0xFFF3E6D6),
                      ),
                      _chip(
                        waiting
                            ? FarmText.waiting
                            : next == null
                            ? FarmText.breeding
                            : FarmText.nextAnimal(next.ceil()),
                        waiting
                            ? const Color(0xFFE0703A)
                            : const Color(0xFF2B1B14),
                        const Color(0xFFF3E6D6),
                      ),
                      if (config.truckLevel > 0)
                        _chip(
                          FarmText.trucks(
                            game.farmWarehouse,
                            config.truckSpitsPerSecond,
                            config.truckCostPerSecond,
                            running: game.money > 0,
                          ),
                          const Color(0xFF2B1B14),
                          const Color(0xFFFFD38A),
                          icon: Icons.local_shipping,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Semantics(
                      label: FarmText.status(
                        game.farmAnimals,
                        config.farmAnimalCapacity,
                        waiting: waiting,
                      ),
                      child: LayoutBuilder(
                        builder: (context, box) =>
                            _scene(FarmLayout(box.biggest), stage),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _scene(FarmLayout layout, int stage) {
    final inner = layout.penInner;
    final gate = game.gate;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            key: const ValueKey('farm-scene'),
            painter: ComicFarmScenePainter(
              layout: layout,
              stage: stage,
              housings: game.config.housingCount,
              time: game.time,
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: GatePainter(
                layout: layout,
                stage: stage,
                time: game.time,
                busy: gate.inside.isNotEmpty,
                hasSpits: gate.output.isNotEmpty,
              ),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: inner,
          child: HerdView(
            herd: game.herd,
            frame: frame,
            animalTier: game.config.animalTier,
            doorY: (layout.door.dy - inner.top) / inner.height,
          ),
        ),
        for (final spit in gate.output)
          _spit(layout, spit.id, spit.slot, spit.age),
      ],
    );
  }

  Widget _spit(FarmLayout layout, int id, int slot, double age) {
    final at = layout.spitPosition(slot, age);
    final height = layout.spitHeight + 12;
    final width = height * 0.7;
    return Positioned(
      left: at.dx - width / 2,
      top: at.dy - height + 2,
      width: width,
      height: height,
      child: GateSpitButton(
        key: ValueKey('gate-spit-$id'),
        time: game.time + id * 0.7,
        onTap: () => onCollect(id),
      ),
    );
  }

  Widget _chip(String text, Color bg, Color fg, {IconData? icon}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFF3E6D6), width: 1.5),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    ),
  );
}
