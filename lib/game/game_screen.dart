import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../strings/game_screen.dart';
import '../strings/upgrade_panel.dart';
import 'config.dart';
import 'game_audio.dart';
import 'game_painter.dart';
import '../strings/farm_button.dart';
import '../strings/restaurant_map.dart';
import 'alu_sign.dart';
import 'farm_view.dart';
import 'restaurant_map.dart';
import 'game_state.dart';
import 'genetics_lab.dart';
import 'knife_cursor.dart';
import 'save_store.dart';
import 'shop_background.dart';
import 'upgrade_board.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.store});

  /// Lokaler Spielstand. `null` = nichts speichern (z. B. in Tests).
  final SaveStore? store;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _audio = GameAudio();
  late final GameState _game;
  late final Ticker _ticker;
  final _frame = ValueNotifier<int>(0);
  final _pop = ValueNotifier<bool>(false);
  final _stats = ValueNotifier<int>(0);
  final _knifePosition = ValueNotifier<Offset?>(null);
  final _counterKey = GlobalKey();
  final _stackKey = GlobalKey();

  Duration _last = Duration.zero;
  ui.Picture? _bg;
  Size? _bgSize;
  int _bgIngredients = 0;
  int _bgRenovation = 0;
  bool _bgCutter = false;
  int? _pointer;
  bool _hintVisible = true;
  bool _upgradesOpen = false;
  bool _farmOpen = false;
  late bool _farmVisited;
  bool _mapOpen = false;
  late bool _mapVisited;
  bool _subsOpen = false;

  /// Upgrade, dessen Beschreibung auf dem Aushang aufgeklappt ist.
  String? _expandedUpgrade;
  bool _resetArmed = false;
  Timer? _resetTimer;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final save = widget.store?.load() ?? const SaveData();
    _farmVisited = save.farmVisited;
    _mapVisited = save.mapVisited;
    _game = GameState(
      config: buildConfig(save.levels),
      doener: save.doener,
      total: save.total,
      levels: {...save.levels},
      money: save.money,
      satisfaction: save.satisfaction,
      meatLeft: save.meatLeft,
      stock: save.stock,
      farmAnimals: save.farmAnimals,
      spits: save.spits,
      restaurants: save.restaurants,
      cutterMeatLeft: save.cutterMeatLeft,
      gateSpits: save.gateSpits,
      researchedTraits: save.researchedTraits,
      activeCross: save.activeCross,
      farmWarehouse: save.farmWarehouse,
      truckProgress: save.truckProgress,
      farmMeatActive: save.farmMeatActive,
      cutterFarmMeatActive: save.cutterFarmMeatActive,
      farmSupplyLost: save.farmSupplyLost,
      farmQualityPenalty: save.farmQualityPenalty,
    );
    _hintVisible = _game.total == 0;
    _game.onChanged = () {
      _save();
      _stats.value++;
    };
    _game.onScored = () {
      if (_hintVisible) setState(() => _hintVisible = false);
      HapticFeedback.lightImpact();
    };
    _game.onSold = _audio.sale;
    _game.onFlyerArrived = () {
      _pop.value = true;
      Future.delayed(const Duration(milliseconds: 90), () {
        if (mounted) _pop.value = false;
      });
    };
    _ticker = createTicker(_tick)..start();
  }

  void _save() {
    widget.store?.save(
      SaveData(
        doener: _game.doener,
        total: _game.total,
        levels: _game.levels,
        money: _game.money,
        satisfaction: _game.satisfaction,
        meatLeft: _game.meatLeft,
        stock: _game.stock,
        farmAnimals: _game.farmAnimalsToSave,
        farmVisited: _farmVisited,
        spits: _game.spits,
        restaurants: Map.of(_game.restaurants),
        mapVisited: _mapVisited,
        cutterMeatLeft: _game.cutterSpit.meatLeft,
        gateSpits: _game.gate.pending(_game.config),
        researchedTraits: _game.researchedTraits.toList(),
        activeCross: _game.activeCross,
        farmWarehouse: _game.farmWarehouse,
        truckProgress: _game.truckProgress,
        farmMeatActive: _game.farmMeatActive,
        cutterFarmMeatActive: _game.cutterFarmMeatActive,
        farmSupplyLost: _game.farmSupplyLost,
        farmQualityPenalty: _game.farmQualityPenalty,
      ),
    );
  }

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;
    _game.counterTarget = _counterCenter();
    _game.update(dt, reduceMotion: _reduceMotion);
    _audio.update(dt);
    _frame.value++;
  }

  Offset? _counterCenter() {
    final box = _counterKey.currentContext?.findRenderObject() as RenderBox?;
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || stack == null || !box.hasSize) return null;
    return stack.globalToLocal(box.localToGlobal(box.size.center(Offset.zero)));
  }

  void _onReset() {
    unawaited(_audio.unlock());
    if (!_resetArmed) {
      setState(() => _resetArmed = true);
      _resetTimer = Timer(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _resetArmed = false);
      });
      return;
    }
    _resetTimer?.cancel();
    _farmVisited = false;
    _farmOpen = false;
    _mapVisited = false;
    _mapOpen = false;
    _game.reset();
    _stats.value++;
    _save();
    setState(() {
      _resetArmed = false;
      _hintVisible = true;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _audio.setActive(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_audio.dispose());
    _ticker.dispose();
    _resetTimer?.cancel();
    _bg?.dispose();
    _frame.dispose();
    _pop.dispose();
    _stats.dispose();
    _knifePosition.dispose();
    super.dispose();
  }

  void _ensureLayout(Size size) {
    final ingredients = _game.config.ingredients;
    final renovation = _game.config.renovation;
    final cutter = _game.config.cutterOwned;
    if (_bgSize == size &&
        _bgIngredients == ingredients &&
        _bgRenovation == renovation &&
        _bgCutter == cutter) {
      return;
    }
    _bgRenovation = renovation;
    if (_bgSize != size || _bgCutter != cutter) {
      _game.layout = ShopLayout.fromSize(size, withCutter: cutter);
    }
    _bgCutter = cutter;
    _bgSize = size;
    _bgIngredients = ingredients;
    _bg?.dispose();
    _bg = buildShopBackground(
      _game.layout!,
      ingredients: ingredients,
      renovation: renovation,
    );
  }

  @override
  Widget build(BuildContext context) {
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFF2A2320),
      body: LayoutBuilder(
        builder: (context, constraints) {
          _ensureLayout(constraints.biggest);
          final skewerZone = _game.layout!.skewerZone;
          return Stack(
            key: _stackKey,
            children: [
              Positioned.fill(
                child: MouseRegion(
                  cursor: SystemMouseCursors.basic,
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) {
                      unawaited(_audio.unlock());
                      if (_pointer != null) return;
                      _pointer = e.pointer;
                      _knifePosition.value =
                          skewerZone.contains(e.localPosition)
                          ? e.localPosition
                          : null;
                      _game.startCut(e.localPosition);
                    },
                    onPointerMove: (e) {
                      if (_pointer != null && e.pointer != _pointer) return;
                      if (e.kind == PointerDeviceKind.mouse ||
                          e.pointer == _pointer) {
                        _knifePosition.value =
                            skewerZone.contains(e.localPosition)
                            ? e.localPosition
                            : null;
                      }
                      if (e.pointer == _pointer) _game.moveCut(e.localPosition);
                    },
                    onPointerUp: (e) {
                      if (e.pointer != _pointer) return;
                      _pointer = null;
                      _knifePosition.value =
                          e.kind == PointerDeviceKind.mouse &&
                              skewerZone.contains(e.localPosition)
                          ? e.localPosition
                          : null;
                      _game.endCut();
                    },
                    onPointerCancel: (e) {
                      if (e.pointer != _pointer) return;
                      _pointer = null;
                      _knifePosition.value = null;
                      _game.endCut();
                    },
                    child: Semantics(
                      label: GameScreenStrings.skewerSemantics,
                      child: CustomPaint(
                        painter: GamePainter(
                          state: _game,
                          background: _bg,
                          reduceMotion: _reduceMotion,
                          repaint: _frame,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fromRect(
                rect: skewerZone,
                child: MouseRegion(
                  key: const ValueKey('skewer-zone'),
                  cursor: SystemMouseCursors.none,
                  opaque: false,
                  hitTestBehavior: HitTestBehavior.translucent,
                  onEnter: (e) {
                    if (_pointer == null) {
                      _knifePosition.value =
                          e.localPosition + skewerZone.topLeft;
                    }
                  },
                  onHover: (e) {
                    if (_pointer == null) {
                      _knifePosition.value =
                          e.localPosition + skewerZone.topLeft;
                    }
                  },
                  onExit: (_) {
                    if (_pointer == null) _knifePosition.value = null;
                  },
                  child: const SizedBox.expand(),
                ),
              ),
              // Klick in die Bude neben der Wiese schließt sie.
              if (_farmOpen && hasFarmland(_game.levels))
                Positioned.fill(
                  child: GestureDetector(
                    key: const ValueKey('farm-close-area'),
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => setState(() => _farmOpen = false),
                  ),
                ),
              _farmPanel(constraints.biggest),
              // Klick in die Bude neben der Karte schließt sie.
              if (_mapOpen && hasChain(_game.levels))
                Positioned.fill(
                  child: GestureDetector(
                    key: const ValueKey('map-close-area'),
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => setState(() => _mapOpen = false),
                  ),
                ),
              _mapPanel(constraints.biggest),
              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: IgnorePointer(
                      // Auf schmalen Bildschirmen verkleinern statt abschneiden.
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth - 24,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _counter(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _statsRow(),
                        // Hinweis blendet aus und gibt dann den Platz frei.
                        AnimatedSize(
                          duration: const Duration(milliseconds: 400),
                          child: _hintVisible
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: IgnorePointer(child: _hint()),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _newSpitOverlay(),
              _cutterSpitButton(),
              _farmButton(constraints.biggest),
              _mapButton(constraints.biggest),
              _upgradePanel(constraints.biggest),
              Positioned.fill(child: KnifeCursor(position: _knifePosition)),
            ],
          );
        },
      ),
    );
  }

  /// Oben: Kundenzufriedenheit, Kasse und verfügbare Dürüm auf der Theke.
  Widget _counter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF332B32),
        border: Border.all(color: const Color(0xFFF0BE78), width: 2.5),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(13),
          topRight: Radius.circular(8),
          bottomLeft: Radius.circular(7),
          bottomRight: Radius.circular(12),
        ),
        boxShadow: const [
          BoxShadow(color: Color(0xFF30232A), offset: Offset(2, 4)),
        ],
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: _stats,
        builder: (context, _, _) {
          final sat = _game.effectiveSatisfaction;
          return IntrinsicHeight(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _topStat(
                  key: const ValueKey('satisfaction'),
                  icon: Icons.sentiment_satisfied,
                  iconColor: const Color(0xFF7BD35A),
                  value: GameScreenStrings.satisfactionValue(sat),
                  label: GameScreenStrings.satisfaction,
                ),
                _divider(),
                _topStat(
                  key: const ValueKey('money'),
                  icon: Icons.euro,
                  iconColor: const Color(0xFFFFD38A),
                  value: formatEuro(_game.money, withSymbol: false),
                  label: GameScreenStrings.cash,
                ),
                _divider(),
                // Verfügbare Dürüm: hierhin fliegen die fertigen Dürüm,
                // der Balken zeigt die Zeit bis zum nächsten Kunden.
                ValueListenableBuilder<bool>(
                  valueListenable: _pop,
                  builder: (context, pop, child) => AnimatedScale(
                    scale: pop ? 1.15 : 1,
                    duration: const Duration(milliseconds: 80),
                    child: child,
                  ),
                  child: ValueListenableBuilder<int>(
                    valueListenable: _frame,
                    builder: (context, _, _) => _topStat(
                      key: _counterKey,
                      icon: Icons.storefront,
                      iconColor: const Color(0xFFE9C98F),
                      value: GameScreenStrings.stockValue(_game.stock),
                      label: GameScreenStrings.stock,
                      bar: _game.stock > 0
                          ? _game.saleProgress / _game.saleIntervalNow()
                          : 0,
                      barColor: const Color(0xFFE9C98F),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _divider() => Container(
    width: 1,
    margin: const EdgeInsets.symmetric(vertical: 4),
    color: const Color(0xFF4A3E36),
  );

  Widget _topStat({
    required Key key,
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
    double? bar,
    Color? barColor,
  }) {
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 5),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFD38A),
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Color(0xFFCDBFAF)),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: 70,
            height: 3,
            child: bar == null
                ? null
                : ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: bar.clamp(0.0, 1.0),
                      backgroundColor: const Color(0xFF3A302A),
                      color: barColor,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _soundButton() {
    return ListenableBuilder(
      listenable: Listenable.merge([_audio.muted, _audio.started]),
      builder: (context, _) {
        final enabled = _audio.started.value && !_audio.muted.value;
        return IconButton(
          tooltip: enabled ? GameScreenStrings.mute : GameScreenStrings.unmute,
          onPressed: () {
            if (enabled) {
              _audio.toggleMute();
            } else {
              if (_audio.muted.value) _audio.toggleMute();
              unawaited(_audio.unlock());
            }
          },
          icon: Icon(
            enabled ? Icons.volume_up : Icons.volume_off,
            color: const Color(0xFFF3E6D6),
          ),
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xCC1B1512),
            minimumSize: const Size(44, 44),
          ),
        );
      },
    );
  }

  /// Unten: Restfleisch am Spieß, Ton und Neustart.
  Widget _statsRow() {
    return ValueListenableBuilder<int>(
      valueListenable: _stats,
      builder: (context, _, _) {
        // Mit dem Gerät auf schmalen Bildschirmen beide Füllstände kurz
        // halten, damit die Zeile nicht umbricht.
        final compact =
            _game.config.cutterOwned && MediaQuery.sizeOf(context).width < 720;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IgnorePointer(
              child: _chip(
                key: const ValueKey('meat'),
                icon: Icons.kebab_dining,
                iconColor: const Color(0xFFC98A4B),
                label: GameScreenStrings.spitStatus(
                  (_game.meatLeft * 100).ceil(),
                  _game.spits,
                  compact: compact,
                ),
                bar: _game.meatLeft,
                barColor: const Color(0xFFC98A4B),
                barWidth: compact ? 48 : 86,
              ),
            ),
            if (_game.config.cutterOwned)
              IgnorePointer(
                child: _chip(
                  key: const ValueKey('cutter-meat'),
                  icon: Icons.precision_manufacturing,
                  iconColor: const Color(0xFF8FB3C8),
                  label: GameScreenStrings.cutterStatus(
                    (_game.cutterSpit.meatLeft * 100).ceil(),
                    compact: compact,
                  ),
                  bar: _game.cutterSpit.meatLeft,
                  barColor: _game.cutterSpit.empty
                      ? const Color(0xFFF0A23A)
                      : const Color(0xFF8FB3C8),
                  barWidth: compact ? 48 : 86,
                ),
              ),
            _soundButton(),
            _resetButton(),
          ],
        );
      },
    );
  }

  Widget _chip({
    required Key key,
    required IconData icon,
    required Color iconColor,
    required String label,
    double? bar,
    Color? barColor,
    double barWidth = 86,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
      decoration: BoxDecoration(
        color: const Color(0xE61B1512),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6A5A50)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFF3E6D6),
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (bar != null) ...[
            const SizedBox(height: 4),
            SizedBox(
              width: barWidth,
              height: 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: bar.clamp(0.0, 1.0),
                  backgroundColor: const Color(0xFF3A302A),
                  color: barColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Leerer Spieß des Geräts: kleiner Knopf über dem hinteren Grill. Nimmt
  /// zuerst einen Spieß vom Lager, sonst wird gekauft.
  Widget _cutterSpitButton() {
    return ValueListenableBuilder<int>(
      valueListenable: _stats,
      builder: (context, _, _) {
        final l = _game.layout!;
        if (!_game.cutterSpitEmpty || _farmOpen || !l.withCutter) {
          return const SizedBox.shrink();
        }
        final b = l.backSpit;
        final stored = _game.spits > 0;
        final cost = _game.config.newSpitCost;
        final label = stored
            ? GameScreenStrings.cutterSpitFromStock
            : GameScreenStrings.cutterSpitBuy(
                formatEuro(math.min(cost, _game.money)),
              );
        final width = math.min(200.0, l.size.width - 8);
        final cx = b.cx.clamp(width / 2 + 4, l.size.width - width / 2 - 4);
        return Positioned(
          key: const ValueKey('cutter-spit'),
          left: cx - width / 2,
          width: width,
          // Mitten auf dem hinteren Gehäuse: frei von Farms-Schild und Lampe.
          top: b.backCase.center.dy - 22,
          height: 44,
          child: Semantics(
            button: true,
            label: GameScreenStrings.cutterSpitSemantics,
            child: Center(
              child: Material(
                color: const Color(0xF21B1512),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: const BorderSide(color: Color(0xFFF0A23A), width: 2),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: () {
                    if (!_game.useStoredCutterSpit()) _game.buyCutterSpit();
                    HapticFeedback.mediumImpact();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.autorenew,
                          size: 15,
                          color: Color(0xFFFFD38A),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFFFD38A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Leerer Spieß: neuen kaufen.
  Widget _newSpitOverlay() {
    return ValueListenableBuilder<int>(
      valueListenable: _stats,
      builder: (context, _, _) {
        if (!_game.spitEmpty || _farmOpen) return const SizedBox.shrink();
        final stored = _game.spits;
        final cost = _game.config.newSpitCost;
        final enough = _game.money >= cost;
        final l = _game.layout!;
        return Positioned(
          left: 16,
          right: 16,
          top: l.top + (l.bot - l.top) * 0.35,
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              constraints: const BoxConstraints(maxWidth: 300),
              decoration: BoxDecoration(
                color: const Color(0xF21B1512),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF0A23A), width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    GameScreenStrings.emptySpit,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFFFD38A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    GameScreenStrings.restockCost(
                      formatEuro(cost),
                      enough: enough,
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: Color(0xFFF3E6D6),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (stored > 0) ...[
                    FilledButton(
                      key: const ValueKey('use-stored-spit'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF7BD35A),
                        foregroundColor: const Color(0xFF1B1512),
                        minimumSize: const Size(44, 44),
                      ),
                      onPressed: () {
                        _game.useStoredSpit();
                        HapticFeedback.mediumImpact();
                      },
                      child: Text(GameScreenStrings.useStoredSpit(stored)),
                    ),
                    const SizedBox(height: 8),
                  ],
                  FilledButton(
                    key: const ValueKey('buy-spit'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFF0A23A),
                      foregroundColor: const Color(0xFF1B1512),
                      minimumSize: const Size(44, 44),
                    ),
                    onPressed: () {
                      _game.buyNewSpit();
                      HapticFeedback.mediumImpact();
                    },
                    child: Text(
                      GameScreenStrings.buySpit(
                        formatEuro(enough ? cost : _game.money),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _hint() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 520),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xD91B1512),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        GameScreenStrings.cuttingHint,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15, height: 1.4, color: Colors.white),
      ),
    );
  }

  // ---------- Farms ----------

  /// Breite der Wiese: Auf breiten Bildschirmen endet sie mitten im Spieß,
  /// damit er am Rand sichtbar bleibt.
  double _farmWidth(Size size) {
    final l = _game.layout!;
    final wide = size.width >= 720;
    // Auf schmalen Bildschirmen fast ganz breit, nur ein Streifen Laden
    // bleibt am Rand sichtbar.
    return wide ? l.cx - l.rt * 0.4 : size.width - 52;
  }

  /// Wiese als Overlay, fährt von links herein.
  Widget _farmPanel(Size size) {
    final width = _farmWidth(size);
    final wide = size.width >= 720;
    final open = _farmOpen && hasFarmland(_game.levels);
    return AnimatedPositioned(
      key: const ValueKey('farm-panel'),
      duration: _reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      top: 0,
      bottom: 0,
      left: open ? 0 : -width - 24,
      width: width,
      child: IgnorePointer(
        ignoring: !open,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.horizontal(right: Radius.circular(22)),
            border: Border(
              right: BorderSide(color: Color(0xFF5A3A1E), width: 4),
            ),
            boxShadow: [BoxShadow(color: Color(0x99000000), blurRadius: 24)],
          ),
          child: SafeArea(
            right: false,
            child: FarmMeadow(
              game: _game,
              frame: _frame,
              // Oben Platz für HUD und Farm-Aushang, unten für Spieß-Anzeige und
              // Knöpfe, damit das Tor frei bleibt.
              // Breit liegen die Knöpfe neben der Wiese, dort bleibt unten
              // weniger frei.
              insets: EdgeInsets.fromLTRB(10, 226, 10, wide ? 110 : 172),
              onCollect: (id) {
                final n = _game.collectGateSpit(id);
                if (n > 0) HapticFeedback.mediumImpact();
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Knopf links oben: Wiese öffnen oder zurück zur Bude.
  Widget _farmButton(Size size) {
    final wide = size.width >= 720;
    return Positioned(
      left: 12,
      top: wide ? 104 : 92,
      child: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: _stats,
          builder: (context, _, _) {
            if (!hasFarmland(_game.levels) || _showMap) {
              return const SizedBox.shrink();
            }
            final highlight = !_farmVisited;
            final ready = !_farmOpen && _game.gateHasSpits;
            final label = _farmOpen
                ? FarmButtonText.back
                : highlight
                ? FarmButtonText.newlyUnlocked
                : FarmButtonText.farms;
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFF42494A), width: 2),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFF3F3E6),
                    Color(0xFF929B9B),
                    Color(0xFFD9DDCF),
                    Color(0xFF677475),
                  ],
                ),
                boxShadow: [
                  const BoxShadow(
                    color: Color(0xAA1B1512),
                    offset: Offset(3, 5),
                  ),
                  if (highlight)
                    const BoxShadow(
                      color: Color(0xCCFFD34D),
                      blurRadius: 18,
                      spreadRadius: 3,
                    ),
                ],
              ),
              padding: const EdgeInsets.all(5),
              child: Stack(
                children: [
                  FilledButton(
                    key: const ValueKey('farm-button'),
                    style: FilledButton.styleFrom(
                      fixedSize: Size((size.width - 40).clamp(0.0, 220.0), 104),
                      backgroundColor: highlight
                          ? const Color(0xFF5D4523)
                          : const Color(0xFF253735),
                      foregroundColor: const Color(0xFFFFF3D0),
                      side: BorderSide(
                        color: highlight
                            ? const Color(0xFFFFD34D)
                            : const Color(0xFF9FBEA5),
                        width: 2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () {
                      setState(() {
                        _farmOpen = !_farmOpen;
                        _farmVisited = true;
                        _mapOpen = false;
                      });
                      if (highlight) _save();
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const ExcludeSemantics(
                          child: Text(
                            FarmButtonText.signHeader,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 3,
                              color: Color(0xFFF0BE78),
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _farmOpen ? Icons.storefront : Icons.agriculture,
                              size: 34,
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                                semanticsLabel: _farmOpen
                                    ? FarmButtonText.back
                                    : highlight
                                    ? FarmButtonText.discover
                                    : FarmButtonText.open,
                              ),
                            ),
                            if (ready)
                              const Icon(
                                Icons.circle,
                                size: 10,
                                semanticLabel: FarmButtonText.harvestReady,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ExcludeSemantics(
                          child: Text(
                            _farmOpen
                                ? FarmButtonText.signBack
                                : FarmButtonText.signAction,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                              color: Color(0xFFFFD34D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Positioned(
                    top: 5,
                    left: 5,
                    child: ExcludeSemantics(
                      child: Icon(
                        Icons.circle,
                        size: 5,
                        color: Color(0xFF9BA5A1),
                      ),
                    ),
                  ),
                  const Positioned(
                    top: 5,
                    right: 5,
                    child: ExcludeSemantics(
                      child: Icon(
                        Icons.circle,
                        size: 5,
                        color: Color(0xFF9BA5A1),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------- Restaurantkarte ----------

  /// Ist die Restaurantkarte gerade offen?
  bool get _showMap => _mapOpen && hasChain(_game.levels);

  /// Stadtplan als Overlay, fährt wie die Wiese von links herein.
  Widget _mapPanel(Size size) {
    // Die Karte braucht Platz: auf breiten Bildschirmen bis zur Leiste.
    final wide = size.width >= 720;
    final width = wide ? size.width - 310 : _farmWidth(size);
    final open = _showMap;
    return AnimatedPositioned(
      key: const ValueKey('map-panel'),
      duration: _reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      top: 0,
      bottom: 0,
      left: open ? 0 : -width - 24,
      width: width,
      child: IgnorePointer(
        ignoring: !open,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.horizontal(right: Radius.circular(22)),
            border: Border(
              right: BorderSide(color: Color(0xFF8C8F88), width: 4),
            ),
            boxShadow: [BoxShadow(color: Color(0x99000000), blurRadius: 24)],
          ),
          child: SafeArea(
            right: false,
            child: ValueListenableBuilder<int>(
              valueListenable: _stats,
              builder: (context, _, _) => RestaurantMap(
                game: _game,
                frame: _frame,
                insets: wide
                    ? const EdgeInsets.fromLTRB(10, 96, 10, 84)
                    : const EdgeInsets.fromLTRB(10, 220, 10, 84),
                legendInset: wide ? 250 : 0,
                onBuy: (id) {
                  if (_game.buySite(id)) HapticFeedback.mediumImpact();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Zweites Schild unter „Farms“: öffnet die Restaurantkarte. Ist die
  /// Karte offen, rückt es an die Stelle des Farm-Schilds.
  Widget _mapButton(Size size) {
    final wide = size.width >= 720;
    final top = wide ? 104.0 : 92.0;
    return ValueListenableBuilder<int>(
      valueListenable: _stats,
      builder: (context, _, _) {
        final show = hasChain(_game.levels) && !_showFarmUpgrades;
        final highlight = !_mapVisited;
        return AnimatedPositioned(
          duration: _reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          left: 12,
          top: _showMap ? top : top + 128,
          child: SafeArea(
            child: !show
                ? const SizedBox.shrink()
                : AluSign(
                    key: const ValueKey('map-button'),
                    width: (size.width - 40).clamp(0.0, 220.0),
                    header: RestaurantMapText.signHeader,
                    label: _showMap
                        ? RestaurantMapText.back
                        : highlight
                        ? RestaurantMapText.signLabelNew
                        : RestaurantMapText.signLabel,
                    action: _showMap
                        ? RestaurantMapText.signClose
                        : RestaurantMapText.signAction,
                    icon: _showMap ? Icons.storefront : Icons.map,
                    semanticsLabel: _showMap
                        ? RestaurantMapText.back
                        : RestaurantMapText.open,
                    highlight: highlight,
                    onPressed: () {
                      setState(() {
                        _mapOpen = !_mapOpen;
                        _mapVisited = true;
                        _farmOpen = false;
                      });
                      if (highlight) _save();
                    },
                  ),
          ),
        );
      },
    );
  }

  /// Upgrades, die die Leiste gerade zeigt: auf der Wiese nur Farm-Upgrades.
  bool get _showFarmUpgrades => _farmOpen && hasFarmland(_game.levels);

  // ---------- Upgrades ----------

  /// Upgrade-Leiste rechts. Auf breiten Bildschirmen immer offen, auf
  /// schmalen als Schublade mit Lasche am rechten Rand.
  Widget _upgradePanel(Size size) {
    final wide = size.width >= 720;
    final width = wide ? 290.0 : (size.width - 56).clamp(200.0, 300.0);
    final open = wide || _upgradesOpen;
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      top: 0,
      bottom: 0,
      right: open ? 0 : -width,
      width: width + (wide ? 0 : 40),
      child: SafeArea(
        left: false,
        child: Row(
          children: [
            if (!wide) _upgradeTab(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 96, 10, 90),
                child: _upgradeList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Alu-Lasche zum Auf- und Zuklappen, mit Punkt wenn etwas bezahlbar ist.
  Widget _upgradeTab() {
    return Align(
      alignment: Alignment.center,
      child: ValueListenableBuilder<int>(
        valueListenable: _stats,
        builder: (context, _, _) {
          final affordable =
              (_showFarmUpgrades
                      ? farmUpgrades
                      : _showMap
                      ? chainUpgrades
                      : [
                          ...upgrades,
                          ...tierTwoUpgrades,
                          ...profiUpgrades,
                          ...cutterUpgrades,
                          ...chainUpgrades,
                        ])
                  .any(_game.canBuyUpgrade);
          return AluTab(
            key: const ValueKey('upgrade-tab'),
            open: _upgradesOpen,
            highlight: affordable && !_upgradesOpen,
            onTap: () => setState(() => _upgradesOpen = !_upgradesOpen),
          );
        },
      ),
    );
  }

  /// Der Aushang: Alurahmen, Leuchtkopf und Rubriken wie auf einem
  /// Fastfood-Menüboard. Gesperrte Rubriken tragen ein „Demnächst“-Schild.
  Widget _upgradeList() {
    return AluFrame(
      child: ValueListenableBuilder<int>(
        valueListenable: _stats,
        builder: (context, _, _) {
          final unlocked = nextTierUnlocked(_game.levels);
          var number = 0;
          List<Widget> rows(List<Upgrade> list) => [
            for (var i = 0; i < list.length; i++) ...[
              if (i > 0) const BoardDivider(),
              _upgradeCard(list[i], '${++number}'),
            ],
          ];
          if (_showFarmUpgrades) {
            return MenuBoard(
              title: UpgradePanelStrings.farmTitle,
              body: ListView(
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  BoardCategory(
                    title: UpgradePanelStrings.categoryFarm,
                    note: UpgradePanelStrings.articles(farmUpgrades.length),
                    tone: BoardCategoryTone.green,
                  ),
                  ...rows(farmUpgrades),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: GeneticsEntryCard(
                      levels: _game.levels,
                      onOpen: () => openGeneticsLab(context, game: _game),
                    ),
                  ),
                ],
              ),
            );
          }
          if (_showMap) {
            return MenuBoard(
              title: UpgradePanelStrings.chainTitle,
              body: ListView(
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  BoardCategory(
                    title: UpgradePanelStrings.categoryChain,
                    note: UpgradePanelStrings.articles(chainUpgrades.length),
                  ),
                  ...rows(chainUpgrades),
                ],
              ),
            );
          }
          return MenuBoard(
            key: const ValueKey('upgrade-list'),
            title: UpgradePanelStrings.title,
            body: ListView(
              padding: const EdgeInsets.only(bottom: 12),
              children: [
                BoardCategory(
                  title: UpgradePanelStrings.categoryShop,
                  note: UpgradePanelStrings.articles(upgrades.length),
                ),
                ...rows(upgrades),
                if (unlocked) ...[
                  BoardCategory(
                    key: const ValueKey('next-tier'),
                    title: UpgradePanelStrings.categoryNew,
                    note: UpgradePanelStrings.fromLevel(nextTierUnlockLevel),
                  ),
                  ...rows(tierTwoUpgrades),
                  if (hasFarmland(_game.levels)) ...[
                    const BoardCategory(
                      key: ValueKey('profi-tier'),
                      title: UpgradePanelStrings.categoryPro,
                      note: UpgradePanelStrings.proCondition,
                      tone: BoardCategoryTone.green,
                    ),
                    ...rows(profiUpgrades),
                    if (chainUnlocked(_game.levels)) ...[
                      const BoardCategory(
                        key: ValueKey('chain-tier'),
                        title: UpgradePanelStrings.categoryChain,
                        note: UpgradePanelStrings.chainTitle,
                      ),
                      ...rows(chainUpgrades),
                    ] else ...[
                      const BoardCategory(
                        title: UpgradePanelStrings.categoryChain,
                        tone: BoardCategoryTone.locked,
                      ),
                      const LockedCategory(
                        condition: UpgradePanelStrings.chainCondition,
                      ),
                    ],
                  ] else ...[
                    const BoardCategory(
                      title: UpgradePanelStrings.categoryPro,
                      tone: BoardCategoryTone.locked,
                    ),
                    const LockedCategory(
                      condition: UpgradePanelStrings.proCondition,
                    ),
                  ],
                ] else ...[
                  const BoardCategory(
                    title: UpgradePanelStrings.categoryNew,
                    tone: BoardCategoryTone.locked,
                  ),
                  LockedCategory(
                    condition: UpgradePanelStrings.allAtLevel(
                      nextTierUnlockLevel,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  /// Eine Zeile des Aushangs für [u]; [number] steht im Kreis links.
  Widget _upgradeCard(Upgrade u, String number, {bool sub = false}) {
    final level = _game.levelOf(u.id);
    final cost = u.nextCost(level);
    final canBuy = _game.canBuyUpgrade(u);
    final maxed = u.isMaxed(level);
    final golden = !maxed && u.goldenLevel == level + 1;
    final hint = maxed ? null : u.hintFor(level + 1);
    final subs = [
      for (final s in cutterUpgrades)
        if (s.parent == u.id) s,
    ];
    final showSubs = subs.isNotEmpty && level > 0;
    final now = u.effect(_game.config);
    final next = u.effect(buildConfig({..._game.levels, u.id: level + 1}));
    final Widget button = maxed
        ? BoughtTag(
            key: ValueKey('buy-${u.id}'),
            label: u.maxLevel == 1
                ? UpgradePanelStrings.purchased
                : UpgradePanelStrings.maxed,
          )
        : PriceTag(
            key: ValueKey('buy-${u.id}'),
            price: formatEuro(cost),
            caption: golden
                ? UpgradePanelStrings.goldCaption
                : u.maxLevel == 1
                ? UpgradePanelStrings.buyCaption
                : UpgradePanelStrings.levelCaption(level + 1),
            enabled: canBuy,
            golden: golden,
            small: sub,
            onPressed: () {
              if (_game.buyUpgrade(u.id)) {
                HapticFeedback.mediumImpact();
                // Neue Zutaten erscheinen im Hintergrund.
                setState(() {});
              }
            },
          );
    final row = MenuRow(
      key: ValueKey('upgrade-${u.id}'),
      number: number,
      name: u.name,
      icon: _upgradeIcon(u.id),
      level: level,
      maxLevel: u.maxLevel,
      levelName: u.levelName(level),
      levelNameKey: ValueKey('level-name-${u.id}'),
      description: u.description,
      effect: maxed ? now : UpgradePanelStrings.effectChange(now, next),
      hint: hint,
      hintKey: golden ? ValueKey('golden-${u.id}') : null,
      golden: golden,
      sub: sub,
      expanded: _expandedUpgrade == u.id,
      onToggle: () => setState(
        () => _expandedUpgrade = _expandedUpgrade == u.id ? null : u.id,
      ),
      button: button,
    );
    if (!showSubs) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Padding(
          padding: const EdgeInsets.fromLTRB(37, 0, 8, 4),
          child: Material(
            color: const Color(0xFF241D19),
            borderRadius: BorderRadius.circular(4),
            child: InkWell(
              key: ValueKey('subs-${u.id}'),
              borderRadius: BorderRadius.circular(4),
              onTap: () => setState(() => _subsOpen = !_subsOpen),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                child: Row(
                  children: [
                    Icon(
                      _subsOpen ? Icons.expand_less : Icons.expand_more,
                      size: 18,
                      color: BoardColors.accent,
                    ),
                    const SizedBox(width: 2),
                    const Expanded(
                      child: Text(
                        UpgradePanelStrings.cutterTitle,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: BoardColors.name,
                        ),
                      ),
                    ),
                    if (!_subsOpen && subs.any(_game.canBuyUpgrade))
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: BoardColors.boughtText,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_subsOpen) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(41, 0, 8, 4),
            child: Text(
              UpgradePanelStrings.cutterHint,
              style: TextStyle(
                fontSize: 11,
                height: 1.3,
                color: BoardColors.description,
              ),
            ),
          ),
          for (var i = 0; i < subs.length; i++) ...[
            if (i > 0) const BoardDivider(indent: 37),
            _upgradeCard(subs[i], String.fromCharCode(97 + i), sub: true),
          ],
        ],
      ],
    );
  }

  IconData _upgradeIcon(String id) => switch (id) {
    'drehung' => Icons.autorenew,
    'heizung' => Icons.local_fire_department,
    'messer' => Icons.content_cut,
    'zutaten' => Icons.eco,
    'farmland' => Icons.grass,
    'behausung' => Icons.house_siding,
    'farmbesser' => Icons.speed,
    'schneider' => Icons.precision_manufacturing,
    'schneider_qualitaet' => Icons.verified,
    'schneider_tempo' => Icons.speed,
    'schneider_messer' => Icons.content_cut,
    'tierart' => Icons.pets,
    'dichte' => Icons.compress,
    'renovierung' => Icons.format_paint,
    'einkaeufer' => Icons.shopping_cart,
    'franchise' => Icons.map,
    'filialleiter' => Icons.badge,
    'marketing' => Icons.campaign,
    _ => Icons.upgrade,
  };

  Widget _resetButton() {
    return Material(
      color: const Color(0xCC1B1512),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xFF6A5A50)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _onReset,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                _resetArmed
                    ? GameScreenStrings.confirmRestart
                    : GameScreenStrings.restart,
                style: const TextStyle(fontSize: 14, color: Color(0xFFF3E6D6)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
