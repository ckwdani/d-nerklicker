import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'game_audio.dart';
import 'game_painter.dart';
import 'game_state.dart';
import 'knife_cursor.dart';
import 'player_name_prompt.dart';
import 'save_store.dart';
import 'shop_art.dart';
import 'shop_background.dart';
import 'shop_ui.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.store});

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
  late String _playerName;
  Duration _last = Duration.zero;
  ShopArt? _art;
  ui.Picture? _bg;
  Size? _bgSize;
  int? _pointer;
  bool _hintVisible = true;
  bool _upgradesOpen = false;
  bool _resetArmed = false;
  Timer? _resetTimer;
  bool _reduceMotion = false;

  bool get _needsName => _playerName.isEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final save = widget.store?.load() ?? const SaveData();
    _playerName = save.playerName;
    _game = GameState(
      config: buildConfig(save.levels),
      doener: save.doener,
      total: save.total,
      levels: {...save.levels},
      money: save.money,
      satisfaction: save.satisfaction,
      meatLeft: save.meatLeft,
      stock: save.stock,
    );
    _audio.setActive(!_needsName);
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
    unawaited(_loadArt());
  }

  Future<void> _loadArt() async {
    final art = await ShopArt.load();
    if (!mounted) {
      art.dispose();
      return;
    }
    setState(() {
      _art = art;
      _bgSize = null;
    });
  }

  void _save() {
    unawaited(
      widget.store?.save(
        SaveData(
          playerName: _playerName,
          doener: _game.doener,
          total: _game.total,
          levels: _game.levels,
          money: _game.money,
          satisfaction: _game.satisfaction,
          meatLeft: _game.meatLeft,
          stock: _game.stock,
        ),
      ),
    );
  }

  void _nameSubmitted(String name) {
    final normalized = SaveData.normalizePlayerName(name);
    if (normalized.isEmpty) return;
    setState(() => _playerName = normalized);
    _save();
    _audio.setActive(true);
    unawaited(_audio.unlock());
  }

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;
    if (_needsName) return;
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
    _pointer = null;
    _knifePosition.value = null;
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
    _audio.setActive(state == AppLifecycleState.resumed && !_needsName);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_audio.dispose());
    _ticker.dispose();
    _resetTimer?.cancel();
    _bg?.dispose();
    _art?.dispose();
    _frame.dispose();
    _pop.dispose();
    _stats.dispose();
    _knifePosition.dispose();
    super.dispose();
  }

  void _ensureLayout(Size size) {
    if (_bgSize == size) return;
    _bgSize = size;
    _game.layout = ShopLayout.fromSize(size);
    _bg?.dispose();
    _bg = buildShopBackground(_game.layout!, art: _art);
  }

  @override
  Widget build(BuildContext context) {
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFF2A2320),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            _ensureLayout(constraints.biggest);
            final layout = _game.layout!;
            return Stack(
              key: _stackKey,
              fit: StackFit.expand,
              children: [
                Positioned.fill(child: _playArea(layout)),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: layout.headerHeight,
                  child: ValueListenableBuilder<int>(
                    valueListenable: _stats,
                    builder: (context, _, _) => ShopHeader(
                      name: _playerName,
                      wide: layout.isWide,
                      satisfaction: ShopCounter(
                        key: const ValueKey('satisfaction'),
                        icon: Icons.sentiment_satisfied,
                        value: _number(_game.effectiveSatisfaction),
                        label: 'Zufriedenheit',
                        green: true,
                      ),
                      money: ShopCounter(
                        key: const ValueKey('money'),
                        icon: Icons.euro,
                        value: formatEuro(_game.money).replaceAll(' €', ''),
                        label: 'Kasse',
                      ),
                      stock: ValueListenableBuilder<int>(
                        valueListenable: _frame,
                        builder: (context, _, _) =>
                            ValueListenableBuilder<bool>(
                              valueListenable: _pop,
                              builder: (context, pop, _) => AnimatedScale(
                                scale: pop ? 1.08 : 1,
                                duration: const Duration(milliseconds: 80),
                                child: ShopCounter(
                                  key: _counterKey,
                                  icon: Icons.kebab_dining,
                                  value: '${_game.stock}',
                                  label: 'Dürüm da',
                                ),
                              ),
                            ),
                      ),
                    ),
                  ),
                ),
                if (layout.isWide)
                  Positioned.fromRect(
                    rect: layout.upgradesBounds.deflate(10),
                    child: _upgradeBoard(),
                  ),
                if (_hintVisible && !_needsName)
                  Positioned(
                    left: layout.stageBounds.left + 12,
                    right: constraints.maxWidth - layout.stageBounds.right + 12,
                    bottom: layout.footerHeight + 12,
                    child: const IgnorePointer(
                      child: Text(
                        'Von oben nach unten schneiden. Nur braunes Fleisch zählt.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          shadows: [Shadow(color: Colors.black, blurRadius: 5)],
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: layout.footerHeight,
                  child: ValueListenableBuilder<int>(
                    valueListenable: _stats,
                    builder: (context, _, _) => ShopFooter(
                      meat: _meatCounter(),
                      sound: _soundButton(layout.isWide),
                      reset: ShopButton(
                        label: _resetArmed ? 'Wirklich?' : 'Neu starten',
                        onPressed: _onReset,
                      ),
                      upgrades: layout.isWide
                          ? null
                          : IconButton(
                              key: const ValueKey('upgrade-tab'),
                              tooltip: 'Upgrades',
                              onPressed: () => setState(
                                () => _upgradesOpen = !_upgradesOpen,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: shopBlue,
                                foregroundColor: const Color(0xFFFFD73B),
                                minimumSize: const Size(44, 48),
                              ),
                              icon: const Icon(Icons.upgrade),
                            ),
                    ),
                  ),
                ),
                if (!layout.isWide && _upgradesOpen) ...[
                  Positioned.fromRect(
                    rect: layout.stageBounds,
                    child: ModalBarrier(
                      color: const Color(0x66000000),
                      onDismiss: () => setState(() => _upgradesOpen = false),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: layout.headerHeight + 8,
                    bottom: layout.footerHeight + 8,
                    width: (constraints.maxWidth - 24).clamp(220.0, 360.0),
                    child: _upgradeBoard(
                      onClose: () => setState(() => _upgradesOpen = false),
                    ),
                  ),
                ],
                _newSpitOverlay(layout),
                Positioned.fill(child: KnifeCursor(position: _knifePosition)),
                if (_needsName) ...[
                  const Positioned.fill(
                    child: ModalBarrier(
                      dismissible: false,
                      color: Color(0xA6000000),
                    ),
                  ),
                  Positioned.fill(
                    child: PlayerNamePrompt(onSubmitted: _nameSubmitted),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _playArea(ShopLayout layout) {
    final zone = layout.skewerZone;
    return MouseRegion(
      cursor: SystemMouseCursors.basic,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          unawaited(_audio.unlock());
          if (_pointer != null) return;
          _pointer = event.pointer;
          _knifePosition.value = zone.contains(event.localPosition)
              ? event.localPosition
              : null;
          _game.startCut(event.localPosition);
        },
        onPointerMove: (event) {
          if (_pointer != null && event.pointer != _pointer) return;
          if (event.kind == PointerDeviceKind.mouse ||
              event.pointer == _pointer) {
            _knifePosition.value = zone.contains(event.localPosition)
                ? event.localPosition
                : null;
          }
          if (event.pointer == _pointer) _game.moveCut(event.localPosition);
        },
        onPointerUp: (event) {
          if (event.pointer != _pointer) return;
          _pointer = null;
          _knifePosition.value =
              event.kind == PointerDeviceKind.mouse &&
                  zone.contains(event.localPosition)
              ? event.localPosition
              : null;
          _game.endCut();
        },
        onPointerCancel: (event) {
          if (event.pointer != _pointer) return;
          _pointer = null;
          _knifePosition.value = null;
          _game.endCut();
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                label: 'Dönerspieß. Nach unten ziehen, um zu schneiden.',
                child: CustomPaint(
                  painter: GamePainter(
                    state: _game,
                    background: _bg,
                    art: _art,
                    reduceMotion: _reduceMotion,
                    repaint: _frame,
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: zone,
              child: MouseRegion(
                key: const ValueKey('skewer-zone'),
                cursor: SystemMouseCursors.none,
                opaque: false,
                hitTestBehavior: HitTestBehavior.translucent,
                onEnter: (event) {
                  if (_pointer == null) {
                    _knifePosition.value = event.localPosition + zone.topLeft;
                  }
                },
                onHover: (event) {
                  if (_pointer == null) {
                    _knifePosition.value = event.localPosition + zone.topLeft;
                  }
                },
                onExit: (_) {
                  if (_pointer == null) _knifePosition.value = null;
                },
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _upgradeBoard({VoidCallback? onClose}) => ValueListenableBuilder<int>(
    valueListenable: _stats,
    builder: (context, _, _) => ShopUpgradeBoard(
      game: _game,
      onClose: onClose,
      onBuy: (id) {
        if (_game.buyUpgrade(id)) HapticFeedback.mediumImpact();
      },
    ),
  );

  Widget _meatCounter() => IgnorePointer(
    child: Container(
      key: const ValueKey('meat'),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      decoration: BoxDecoration(
        color: shopBlue,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFAFB1AC), width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            offset: Offset(0, 3),
            blurRadius: 3,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            child: Text(
              'Spieß ${(_game.meatLeft * 100).ceil()} %',
              style: const TextStyle(
                fontSize: 26,
                height: 1.15,
                fontWeight: FontWeight.w900,
                color: Color(0xFFFFEDCA),
              ),
            ),
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _game.meatLeft,
              minHeight: 10,
              backgroundColor: const Color(0xFF0B1019),
              color: const Color(0xFFFFCA00),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _soundButton(bool wide) => ListenableBuilder(
    listenable: Listenable.merge([_audio.muted, _audio.started]),
    builder: (context, _) {
      final enabled = _audio.started.value && !_audio.muted.value;
      return IconButton(
        tooltip: enabled ? 'Ton ausschalten' : 'Ton einschalten',
        onPressed: () {
          if (enabled) {
            _audio.toggleMute();
          } else {
            if (_audio.muted.value) _audio.toggleMute();
            unawaited(_audio.unlock());
          }
        },
        style: IconButton.styleFrom(
          backgroundColor: shopBlue,
          foregroundColor: const Color(0xFFFFDE96),
          fixedSize: Size(wide ? 68 : 44, wide ? 68 : 48),
          side: const BorderSide(color: Color(0xFFADB0AA), width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        icon: Icon(
          enabled ? Icons.volume_up : Icons.volume_off,
          size: wide ? 38 : 24,
        ),
      );
    },
  );

  Widget _newSpitOverlay(ShopLayout layout) => ValueListenableBuilder<int>(
    valueListenable: _stats,
    builder: (context, _, _) {
      if (!_game.spitEmpty) return const SizedBox.shrink();
      final cost = _game.config.newSpitCost;
      return Positioned.fromRect(
        rect: layout.stageBounds.deflate(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 330),
            child: ShopFrame(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Der Spieß ist leer!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: shopBlue,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Ein neuer Spieß kostet ${formatEuro(cost)}.',
                      style: const TextStyle(color: shopInk),
                    ),
                    if (_game.money < cost)
                      const Text(
                        'Das Geld reicht nicht. Der Lieferant nimmt deine ganze Kasse.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: shopInk),
                      ),
                    const SizedBox(height: 12),
                    ShopButton(
                      key: const ValueKey('buy-spit'),
                      label:
                          'Neuer Spieß (${formatEuro(_game.money < cost ? _game.money : cost)})',
                      onPressed: () {
                        _game.buyNewSpit();
                        HapticFeedback.mediumImpact();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

String _number(double value) => value == value.roundToDouble()
    ? '${value.toInt()}'
    : value.toStringAsFixed(1).replaceAll('.', ',');
