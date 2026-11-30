import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../strings/farm_button.dart';
import '../strings/game_screen.dart';
import '../strings/shop.dart';
import '../strings/restaurant_map.dart';
import '../strings/upgrade_panel.dart';
import 'alu_sign.dart';
import 'classic_ui.dart';
import 'config.dart';
import 'farm_view.dart';
import 'game_audio.dart';
import 'game_painter.dart';
import 'game_state.dart';
import 'knife_cursor.dart';
import 'player_name_prompt.dart';
import 'restaurant_map.dart';
import 'save_store.dart';
import 'shop_art.dart';
import 'shop_background.dart';
import 'shop_ui.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.store, this.audio, this.preloadedArt});

  final SaveStore? store;

  /// Owned and disposed by this screen, including when injected in input tests.
  final GameAudio? audio;

  /// An already decoded scene, supplied by a host that owns its lifetime.
  final ShopArt? preloadedArt;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final GameAudio _audio;
  late final GameState _game;
  late final Ticker _ticker;
  final _frame = ValueNotifier<int>(0);
  final _pausedFarmFrame = ValueNotifier<int>(0);
  final _pop = ValueNotifier<bool>(false);
  final _stats = ValueNotifier<int>(0);
  final _knifePosition = ValueNotifier<Offset?>(null);
  final _counterKey = GlobalKey();
  final _stackKey = GlobalKey();
  late String _playerName;
  late bool _classicSkin;
  Duration _last = Duration.zero;
  ShopArt? _art;
  int _imagesLoaded = 0;
  int _imagesTotal = 0;
  bool _artLoading = false;
  bool _artFailed = false;
  ui.Picture? _bg;
  Size? _bgSize;
  int _bgIngredients = 0;
  int _bgRenovation = 0;
  int? _pointer;
  bool _crispContact = false;
  bool _hintVisible = true;
  bool _upgradesOpen = false;
  bool _farmOpen = false;
  late bool _farmVisited;
  bool _mapOpen = false;
  late bool _mapVisited;
  bool _resetArmed = false;
  Timer? _resetTimer;
  bool _reduceMotion = false;

  bool get _needsName => _playerName.isEmpty;
  bool get _showFarmUpgrades => _farmOpen && hasFarmland(_game.levels);
  bool get _showMap => _mapOpen && hasChain(_game.levels);

  @override
  void initState() {
    super.initState();
    _audio = widget.audio ?? GameAudio();
    _knifePosition.addListener(_syncKnife);
    WidgetsBinding.instance.addObserver(this);
    final save = widget.store?.load() ?? const SaveData();
    _playerName = save.playerName;
    _art = widget.preloadedArt;
    _classicSkin = save.classicSkin;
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
      farmTimer: save.farmTimer,
      spits: save.spits,
      restaurants: save.restaurants,
      gateSpits: save.gateSpits,
      researchedTraits: save.researchedTraits,
      activeCross: save.activeCross,
      farmWarehouse: save.farmWarehouse,
      truckProgress: save.truckProgress,
      farmMeatActive: save.farmMeatActive,
      farmSupplyLost: save.farmSupplyLost,
      farmQualityPenalty: save.farmQualityPenalty,
    );
    _audio.setActive(_art != null && !_needsName);
    _audio.setFlyEnabled(_game.config.renovation < 2);
    _hintVisible = _game.total == 0;
    _game.onChanged = () {
      _audio.setFlyEnabled(_game.config.renovation < 2);
      _save();
      _stats.value++;
      if (_bgIngredients != _game.config.ingredients ||
          _bgRenovation != _game.config.renovation) {
        setState(() {});
      }
    };
    _game.onScored = () {
      if (_hintVisible) setState(() => _hintVisible = false);
      HapticFeedback.lightImpact();
    };
    _game.onSold = _audio.sale;
    _game.onPortionOutcome = _audio.portion;
    _game.onFlyerArrived = () {
      _pop.value = true;
      Future.delayed(const Duration(milliseconds: 90), () {
        if (mounted) _pop.value = false;
      });
    };
    _ticker = createTicker(_tick);
    if (_art == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_loadArt());
      });
    } else {
      _ticker.start();
    }
  }

  Future<void> _loadArt() async {
    if (_artLoading) return;
    setState(() {
      _artLoading = true;
      _artFailed = false;
      _imagesLoaded = 0;
      _imagesTotal = 0;
    });
    try {
      final art = await ShopArt.load(
        onProgress: (loaded, total) {
          if (mounted) {
            setState(() {
              _imagesLoaded = loaded;
              _imagesTotal = total;
            });
          }
        },
      );
      if (!mounted) {
        art.dispose();
        return;
      }
      setState(() {
        _art = art;
        _artLoading = false;
        _bgSize = null;
      });
      _audio.setActive(!_needsName);
      _ticker.start();
    } catch (_) {
      if (mounted) {
        setState(() {
          _artLoading = false;
          _artFailed = true;
        });
      }
    }
  }

  Widget _loadingScreen() => ColoredBox(
    key: const ValueKey('shop-loading'),
    color: const Color(0xFF261E23),
    child: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.restaurant,
                    size: 64,
                    color: Color(0xFFF0BE78),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    ShopText.appTitle,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFF1D9),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _artFailed
                        ? GameScreenStrings.loadingFailed
                        : GameScreenStrings.loadingImages,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFFFF1D9)),
                  ),
                  const SizedBox(height: 14),
                  if (_artFailed)
                    FilledButton.icon(
                      onPressed: () => unawaited(_loadArt()),
                      icon: const Icon(Icons.refresh),
                      label: const Text(GameScreenStrings.retryLoading),
                    )
                  else ...[
                    LinearProgressIndicator(
                      value: _imagesTotal == 0
                          ? null
                          : _imagesLoaded / _imagesTotal,
                      color: const Color(0xFFF0BE78),
                    ),
                    const SizedBox(height: 8),
                    if (_imagesTotal > 0)
                      Text(
                        GameScreenStrings.loadingProgress(
                          _imagesLoaded,
                          _imagesTotal,
                        ),
                        style: const TextStyle(color: Color(0xFFFFF1D9)),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  void _save() {
    unawaited(
      widget.store?.save(
        SaveData(
          playerName: _playerName,
          classicSkin: _classicSkin,
          doener: _game.doener,
          total: _game.total,
          levels: _game.levels,
          money: _game.money,
          satisfaction: _game.satisfaction,
          meatLeft: _game.meatLeft,
          stock: _game.stock,
          farmAnimals: _game.farmAnimalsToSave,
          farmTimer: _game.farmTimer,
          farmVisited: _farmVisited,
          spits: _game.spits,
          restaurants: Map.of(_game.restaurants),
          mapVisited: _mapVisited,
          gateSpits: _game.gate.pending(_game.config),
          researchedTraits: _game.researchedTraits.toList(),
          activeCross: _game.activeCross,
          farmWarehouse: _game.farmWarehouse,
          truckProgress: _game.truckProgress,
          farmMeatActive: _game.farmMeatActive,
          farmSupplyLost: _game.farmSupplyLost,
          farmQualityPenalty: _game.farmQualityPenalty,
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

  void _toggleSkin() {
    setState(() {
      _classicSkin = !_classicSkin;
      _bgSize = null;
    });
    _save();
  }

  void _tick(Duration elapsed) {
    final audioDt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, .25);
    final dt = audioDt.clamp(0.0, .05);
    _last = elapsed;
    if (_needsName) return;
    _game.counterTarget = _counterCenter();
    _game.update(dt, reduceMotion: _reduceMotion);
    // Audio envelopes/cooldowns follow real time, not the physics step cap.
    _audio.update(audioDt);
    _frame.value++;
  }

  Offset? _counterCenter() {
    final box = _counterKey.currentContext?.findRenderObject() as RenderBox?;
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || stack == null || !box.hasSize) return null;
    return stack.globalToLocal(box.localToGlobal(box.size.center(Offset.zero)));
  }

  void _onReset() {
    _crispContact = false;
    _audio.shave(false);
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
    _audio.reset();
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
    if (state != AppLifecycleState.resumed) {
      _knifePosition.value = null;
      _crispContact = false;
      _pointer = null;
      _game.endCut();
    }
    _audio.setActive(state == AppLifecycleState.resumed && !_needsName);
  }

  void _syncKnife() => _audio.knifeVisible(_knifePosition.value != null);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_audio.dispose());
    _ticker.dispose();
    _resetTimer?.cancel();
    _bg?.dispose();
    if (widget.preloadedArt == null) _art?.dispose();
    _frame.dispose();
    _pausedFarmFrame.dispose();
    _pop.dispose();
    _stats.dispose();
    _knifePosition.removeListener(_syncKnife);
    _knifePosition.dispose();
    super.dispose();
  }

  void _ensureLayout(Size size) {
    final ingredients = _game.config.ingredients;
    final renovation = _game.config.renovation;
    if (_bgSize == size &&
        _bgIngredients == ingredients &&
        _bgRenovation == renovation) {
      return;
    }
    if (_game.layout?.size != size) {
      _game.layout = ShopLayout.fromSize(size);
    }
    _bgSize = size;
    _bgIngredients = ingredients;
    _bgRenovation = renovation;
    _bg?.dispose();
    _bg = buildShopBackground(
      _game.layout!,
      art: _classicSkin ? null : _art,
      ingredients: ingredients,
      renovation: renovation,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_art == null) return _loadingScreen();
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
                if (_showFarmUpgrades || _showMap)
                  Positioned.fromRect(
                    rect: layout.stageBounds,
                    child: GestureDetector(
                      key: ValueKey(
                        _showMap ? 'map-close-area' : 'farm-close-area',
                      ),
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) => setState(() {
                        _farmOpen = false;
                        _mapOpen = false;
                      }),
                    ),
                  ),
                _farmPanel(constraints.biggest),
                _mapPanel(layout),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: layout.headerHeight,
                  child: ValueListenableBuilder<int>(
                    valueListenable: _stats,
                    builder: (context, _, _) => _header(layout),
                  ),
                ),
                if (layout.isWide)
                  Positioned.fromRect(
                    rect: _classicSkin
                        ? layout.upgradesBounds.deflate(10)
                        : Rect.fromLTRB(
                            layout.stageBounds.right,
                            layout.headerHeight,
                            constraints.maxWidth,
                            layout.stageBounds.bottom -
                                layout.stageBounds.height * .079,
                          ),
                    child: _upgradeBoard(),
                  ),
                if (layout.isWide &&
                    !_classicSkin &&
                    !_showFarmUpgrades &&
                    !_showMap)
                  Positioned.fromRect(
                    rect: Rect.fromLTRB(
                      layout.stageBounds.right,
                      layout.stageBounds.bottom -
                          layout.stageBounds.height * .079,
                      constraints.maxWidth,
                      layout.stageBounds.bottom,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width:
                                constraints.maxWidth -
                                layout.stageBounds.right -
                                24,
                            child: ValueListenableBuilder<int>(
                              valueListenable: _stats,
                              builder: (context, _, _) =>
                                  ShopUpgradeHint(game: _game, onStone: true),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_hintVisible &&
                    !_needsName &&
                    !_showFarmUpgrades &&
                    !_showMap)
                  Positioned(
                    left: layout.stageBounds.left + 12,
                    right: constraints.maxWidth - layout.stageBounds.right + 12,
                    bottom: layout.footerHeight + 12,
                    child: const IgnorePointer(
                      child: Text(
                        GameScreenStrings.cuttingHint,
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
                    builder: (context, _, _) => _footer(layout),
                  ),
                ),
                _newSpitOverlay(layout),
                if (!_showMap) _farmButton(layout),
                _mapButton(layout),
                if (!layout.isWide && _upgradesOpen) ...[
                  Positioned.fromRect(
                    rect: layout.stageBounds,
                    child: ModalBarrier(
                      color: const Color(0x66000000),
                      onDismiss: () => setState(() => _upgradesOpen = false),
                    ),
                  ),
                  Positioned(
                    right: 56,
                    top: layout.headerHeight + 8,
                    bottom: layout.footerHeight + 8,
                    width: (constraints.maxWidth - 64).clamp(0.0, 360.0),
                    child: _upgradeBoard(
                      onClose: () => setState(() => _upgradesOpen = false),
                    ),
                  ),
                ],
                if (!layout.isWide)
                  Positioned(
                    right: 0,
                    top:
                        layout.headerHeight +
                        (layout.stageBounds.height - 150) / 2,
                    child: Material(
                      key: const ValueKey('upgrade-tab'),
                      color: _classicSkin ? const Color(0xFF28201B) : shopBlue,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.horizontal(
                          left: Radius.circular(12),
                        ),
                        side: BorderSide(color: Color(0xFFFFD73B), width: 2),
                      ),
                      child: InkWell(
                        onTap: () {
                          _knifePosition.value = null;
                          _crispContact = false;
                          _audio.shave(false);
                          setState(() => _upgradesOpen = !_upgradesOpen);
                        },
                        child: const SizedBox(
                          width: 48,
                          height: 150,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.upgrade, color: Color(0xFFFFD73B)),
                              SizedBox(height: 8),
                              RotatedBox(
                                quarterTurns: 1,
                                child: Text(
                                  UpgradePanelStrings.title,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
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

  Widget _header(ShopLayout layout) {
    final satisfaction = _counter(
      key: const ValueKey('satisfaction'),
      icon: Icons.sentiment_satisfied,
      value: GameScreenStrings.satisfactionValue(_game.effectiveSatisfaction),
      label: GameScreenStrings.satisfaction,
      green: true,
    );
    final money = _counter(
      key: const ValueKey('money'),
      icon: Icons.euro,
      value: formatEuro(_game.money).replaceAll(' €', ''),
      label: GameScreenStrings.cash,
    );
    final stock = ValueListenableBuilder<int>(
      valueListenable: _frame,
      builder: (context, _, _) => ValueListenableBuilder<bool>(
        valueListenable: _pop,
        builder: (context, pop, _) => AnimatedScale(
          scale: pop ? 1.08 : 1,
          duration: const Duration(milliseconds: 80),
          child: _counter(
            key: _counterKey,
            icon: Icons.kebab_dining,
            value: GameScreenStrings.stockValue(_game.stock),
            label: GameScreenStrings.stock,
          ),
        ),
      ),
    );
    return _classicSkin
        ? ClassicHeader(satisfaction: satisfaction, money: money, stock: stock)
        : ShopHeader(
            name: _playerName,
            wide: layout.isWide,
            satisfaction: satisfaction,
            money: money,
            stock: stock,
          );
  }

  Widget _counter({
    Key? key,
    required IconData icon,
    required String value,
    required String label,
    bool green = false,
  }) => _classicSkin
      ? ClassicCounter(
          key: key,
          icon: icon,
          value: value,
          label: label,
          green: green,
        )
      : ShopCounter(
          key: key,
          icon: icon,
          value: value,
          label: label,
          green: green,
        );

  Widget _footer(ShopLayout layout) {
    final skin = Tooltip(
      message: _classicSkin
          ? GameScreenStrings.photoSkin
          : GameScreenStrings.classicSkin,
      child: TextButton.icon(
        key: const ValueKey('skin-toggle'),
        onPressed: _toggleSkin,
        style: TextButton.styleFrom(
          backgroundColor: _classicSkin ? const Color(0xFF28201B) : shopBlue,
          foregroundColor: const Color(0xFFFFDE96),
          minimumSize: const Size(80, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          side: const BorderSide(color: Color(0xFFADB0AA), width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: Icon(_classicSkin ? Icons.photo_camera : Icons.draw, size: 20),
        label: Text(
          _classicSkin
              ? GameScreenStrings.photoLabel
              : GameScreenStrings.comicLabel,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
    final meat = _classicSkin
        ? ClassicMeatCounter(
            key: const ValueKey('meat'),
            meatLeft: _game.meatLeft,
            spits: _game.spits,
          )
        : _meatCounter();
    final sound = _soundButton(layout.isWide);
    final reset = _button(
      label: _resetArmed
          ? GameScreenStrings.confirmRestart
          : GameScreenStrings.restart,
      onPressed: _onReset,
    );
    return _classicSkin
        ? ClassicFooter(skin: skin, meat: meat, sound: sound, reset: reset)
        : ShopFooter(skin: skin, meat: meat, sound: sound, reset: reset);
  }

  Widget _button({
    Key? key,
    required String label,
    required VoidCallback onPressed,
  }) => _classicSkin
      ? ClassicButton(key: key, label: label, onPressed: onPressed)
      : ShopButton(key: key, label: label, onPressed: onPressed);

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
          _crispContact = false;
          _audio.shave(false);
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
          if (event.pointer == _pointer) {
            _game.moveCut(event.localPosition);
            final contact = _game.shavingContact;
            if (contact != ShavingContact.unchanged) {
              _crispContact = contact == ShavingContact.crisp;
            }
            // Only valid cooked contact sustains the manual cutting texture.
            _audio.shave(_crispContact);
          }
        },
        onPointerUp: (event) {
          if (event.pointer != _pointer) return;
          _crispContact = false;
          _audio.shave(false);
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
          _crispContact = false;
          _audio.shave(false);
          _pointer = null;
          _knifePosition.value = null;
          _game.endCut();
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                label: GameScreenStrings.skewerSemantics,
                child: CustomPaint(
                  painter: GamePainter(
                    state: _game,
                    background: _bg,
                    art: _classicSkin ? null : _art,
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

  Widget _farmPanel(Size size) {
    final layout = _game.layout!;
    final width = layout.isWide ? layout.cx - layout.rt * .4 : size.width - 52;
    return AnimatedPositioned(
      key: const ValueKey('farm-panel'),
      duration: _reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      top: layout.headerHeight,
      bottom: layout.footerHeight,
      left: _showFarmUpgrades ? 0 : -width - 24,
      width: width,
      child: IgnorePointer(
        ignoring: !_showFarmUpgrades,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.horizontal(right: Radius.circular(22)),
            border: Border(
              right: BorderSide(color: Color(0xFF5A3A1E), width: 4),
            ),
            boxShadow: [BoxShadow(color: Color(0x99000000), blurRadius: 24)],
          ),
          child: FarmMeadow(
            game: _game,
            frame: _showFarmUpgrades ? _frame : _pausedFarmFrame,
            insets: const EdgeInsets.fromLTRB(10, 126, 10, 12),
            onCollect: (id) {
              if (_game.collectGateSpit(id) > 0) HapticFeedback.mediumImpact();
            },
          ),
        ),
      ),
    );
  }

  Widget _farmButton(ShopLayout layout) => Positioned(
    left: 12,
    top: layout.headerHeight + 8,
    child: ValueListenableBuilder<int>(
      valueListenable: _stats,
      builder: (context, _, _) {
        final owned = hasFarmland(_game.levels);
        final highlight = owned && !_farmVisited;
        final ready = owned && _game.gateHasSpits;
        void toggleFarm() {
          if (!owned) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text('Kaufe zuerst das Upgrade „Farmland“.'),
                  duration: Duration(seconds: 2),
                ),
              );
            return;
          }
          _crispContact = false;
          _audio.shave(false);
          _knifePosition.value = null;
          setState(() {
            _farmOpen = !_farmOpen;
            _farmVisited = true;
            _mapOpen = false;
          });
          if (highlight) _save();
        }

        if (_classicSkin && owned) {
          return AluSign(
            key: const ValueKey('farm-button'),
            width: (layout.size.width - 40).clamp(0.0, 190.0),
            height: layout.isWide ? 104 : 68,
            header: FarmButtonText.signHeader,
            label: _farmOpen
                ? FarmButtonText.back
                : highlight
                ? FarmButtonText.newlyUnlocked
                : FarmButtonText.farms,
            action: _farmOpen
                ? FarmButtonText.signBack
                : ready
                ? FarmButtonText.harvestReady
                : FarmButtonText.signAction,
            icon: _farmOpen ? Icons.storefront : Icons.agriculture,
            semanticsLabel: _farmOpen
                ? FarmButtonText.back
                : highlight
                ? FarmButtonText.discover
                : FarmButtonText.open,
            highlight: highlight,
            onPressed: toggleFarm,
          );
        }
        return Material(
          key: const ValueKey('farm-button'),
          color: _classicSkin ? const Color(0xFF28201B) : shopBlue,
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: highlight
                  ? const Color(0xFFFFD34D)
                  : owned
                  ? const Color(0xFF9BE37A)
                  : const Color(0xFFAFB1AC),
              width: 2,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: toggleFarm,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: owned ? 104 : 44,
                maxWidth: (layout.size.width - 40).clamp(0.0, 220.0),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (owned)
                      const ExcludeSemantics(
                        child: Text(
                          FarmButtonText.signHeader,
                          style: TextStyle(
                            color: Color(0xFFFFDE96),
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          owned
                              ? (_farmOpen
                                    ? Icons.storefront
                                    : Icons.agriculture)
                              : Icons.lock,
                          size: 20,
                          color: const Color(0xFFFFDE96),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _showFarmUpgrades
                                ? FarmButtonText.back
                                : highlight
                                ? FarmButtonText.newlyUnlocked
                                : FarmButtonText.farms,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            semanticsLabel: _showFarmUpgrades
                                ? FarmButtonText.back
                                : highlight
                                ? FarmButtonText.discover
                                : FarmButtonText.open,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (ready && !_farmOpen) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.circle,
                            size: 9,
                            color: Color(0xFFFFD34D),
                          ),
                        ],
                      ],
                    ),
                    if (owned)
                      ExcludeSemantics(
                        child: Text(
                          _farmOpen
                              ? FarmButtonText.signBack
                              : FarmButtonText.signAction,
                          style: const TextStyle(
                            color: Color(0xFFFFD34D),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _mapPanel(ShopLayout layout) {
    final width = layout.isWide
        ? layout.stageBounds.right
        : layout.size.width - 52;
    return AnimatedPositioned(
      key: const ValueKey('map-panel'),
      duration: _reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      top: layout.headerHeight,
      bottom: layout.footerHeight,
      left: _showMap ? 0 : -width - 24,
      width: width,
      child: IgnorePointer(
        ignoring: !_showMap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.horizontal(right: Radius.circular(22)),
            border: Border(
              right: BorderSide(color: Color(0xFF8C8F88), width: 4),
            ),
            boxShadow: [BoxShadow(color: Color(0x99000000), blurRadius: 24)],
          ),
          child: ValueListenableBuilder<int>(
            valueListenable: _stats,
            builder: (context, _, _) => RestaurantMap(
              game: _game,
              frame: _frame,
              insets: const EdgeInsets.fromLTRB(10, 126, 10, 12),
              onBuy: (id) {
                if (_game.buySite(id)) HapticFeedback.mediumImpact();
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _mapButton(ShopLayout layout) => ValueListenableBuilder<int>(
    valueListenable: _stats,
    builder: (context, _, _) => AnimatedPositioned(
      duration: _reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      left: 12,
      top:
          layout.headerHeight +
          8 +
          (_showMap
              ? 0
              : layout.isWide
              ? 128
              : 96),
      child: !hasChain(_game.levels) || _showFarmUpgrades
          ? const SizedBox.shrink()
          : AluSign(
              key: const ValueKey('map-button'),
              width: (layout.size.width - 40).clamp(0.0, 220.0),
              header: RestaurantMapText.signHeader,
              label: _showMap
                  ? RestaurantMapText.back
                  : !_mapVisited
                  ? RestaurantMapText.signLabelNew
                  : RestaurantMapText.signLabel,
              action: _showMap
                  ? RestaurantMapText.signClose
                  : RestaurantMapText.signAction,
              icon: _showMap ? Icons.storefront : Icons.map,
              semanticsLabel: _showMap
                  ? RestaurantMapText.back
                  : RestaurantMapText.open,
              highlight: !_mapVisited,
              onPressed: () {
                final highlight = !_mapVisited;
                _crispContact = false;
                _audio.shave(false);
                _knifePosition.value = null;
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

  Widget _upgradeBoard({VoidCallback? onClose}) => ValueListenableBuilder<int>(
    valueListenable: _stats,
    builder: (context, _, _) {
      void onBuy(String id) {
        if (_game.buyUpgrade(id)) {
          HapticFeedback.mediumImpact();
          setState(() {});
        }
      }

      return _classicSkin
          ? ClassicUpgradeBoard(
              game: _game,
              onClose: onClose,
              farmMode: _showFarmUpgrades,
              chainMode: _showMap,
              onBuy: onBuy,
            )
          : ShopUpgradeBoard(
              game: _game,
              showUnlockHint: !_game.layout!.isWide,
              onClose: onClose,
              farmMode: _showFarmUpgrades,
              chainMode: _showMap,
              onBuy: onBuy,
            );
    },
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
              GameScreenStrings.spitStatus(
                (_game.meatLeft * 100).ceil(),
                _game.spits,
              ),
              style: TextStyle(
                fontSize: _game.layout!.footerHeight < 80 ? 17 : 26,
                height: 1.15,
                fontWeight: FontWeight.w900,
                color: Color(0xFFFFEDCA),
              ),
            ),
          ),
          SizedBox(height: _game.layout!.footerHeight < 80 ? 3 : 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _game.meatLeft,
              minHeight: _game.layout!.footerHeight < 80 ? 6 : 10,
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
        tooltip: enabled ? GameScreenStrings.mute : GameScreenStrings.unmute,
        onPressed: () {
          if (enabled) {
            _audio.toggleMute();
          } else {
            if (_audio.muted.value) _audio.toggleMute();
            unawaited(_audio.unlock());
          }
        },
        style: IconButton.styleFrom(
          backgroundColor: _classicSkin ? const Color(0xFF28201B) : shopBlue,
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
      if (!_game.spitEmpty || _showFarmUpgrades || _showMap) {
        return const SizedBox.shrink();
      }
      final cost = _game.config.newSpitCost;
      final stored = _game.spits;
      return Positioned.fromRect(
        rect: layout.stageBounds.deflate(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 330),
            child: _panel(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        GameScreenStrings.emptySpit,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: shopBlue,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        GameScreenStrings.restockCost(
                          formatEuro(cost),
                          enough: _game.money >= cost,
                        ),
                        style: const TextStyle(color: shopInk),
                      ),
                      const SizedBox(height: 12),
                      if (stored > 0) ...[
                        _button(
                          key: const ValueKey('use-stored-spit'),
                          label: GameScreenStrings.useStoredSpit(stored),
                          onPressed: () {
                            _game.useStoredSpit();
                            HapticFeedback.mediumImpact();
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                      _button(
                        key: const ValueKey('buy-spit'),
                        label: GameScreenStrings.buySpit(
                          formatEuro(_game.money < cost ? _game.money : cost),
                        ),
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
        ),
      );
    },
  );

  Widget _panel({required Widget child}) =>
      _classicSkin ? ClassicPanel(child: child) : ShopFrame(child: child);
}
