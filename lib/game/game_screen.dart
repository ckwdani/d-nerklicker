import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'game_audio.dart';
import 'game_painter.dart';
import 'game_state.dart';
import 'knife_cursor.dart';
import 'save_store.dart';
import 'shop_background.dart';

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
  final _shown = ValueNotifier<int>(0);
  final _pop = ValueNotifier<bool>(false);
  final _knifePosition = ValueNotifier<Offset?>(null);
  final _counterKey = GlobalKey();
  final _stackKey = GlobalKey();

  Duration _last = Duration.zero;
  ui.Picture? _bg;
  Size? _bgSize;
  int? _pointer;
  bool _hintVisible = true;
  bool _resetArmed = false;
  Timer? _resetTimer;
  bool _reduceMotion = false;

  static const _nf = _GermanNumber();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final save = widget.store?.load() ?? const SaveData();
    _game = GameState(
      config: buildConfig(save.owned),
      doener: save.doener,
      total: save.total,
      owned: {...save.owned},
    );
    _shown.value = _game.shownEuros;
    _hintVisible = _game.total == 0;
    _game.onScored = () {
      _save();
      if (_hintVisible) setState(() => _hintVisible = false);
      HapticFeedback.lightImpact();
      _audio.sale();
    };
    _game.onFlyerArrived = () {
      _shown.value = _game.shownEuros;
      _pop.value = true;
      Future.delayed(const Duration(milliseconds: 90), () {
        if (mounted) _pop.value = false;
      });
    };
    _ticker = createTicker(_tick)..start();
  }

  void _save() {
    widget.store?.save(
      SaveData(doener: _game.doener, total: _game.total, owned: _game.owned),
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
    _game.reset();
    _shown.value = 0;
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
    _shown.dispose();
    _pop.dispose();
    _knifePosition.dispose();
    super.dispose();
  }

  void _ensureLayout(Size size) {
    if (_bgSize == size) return;
    _bgSize = size;
    _game.layout = ShopLayout.fromSize(size);
    _bg?.dispose();
    _bg = buildShopBackground(_game.layout!);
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
                      _game.startCut(
                        e.localPosition,
                        // Mouse input already has the knife sprite cursor.
                        showKnife: e.kind != PointerDeviceKind.mouse,
                      );
                    },
                    onPointerMove: (e) {
                      if (e.kind == PointerDeviceKind.mouse) {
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
                      _game.endCut();
                    },
                    onPointerCancel: (e) {
                      if (e.pointer != _pointer) return;
                      _pointer = null;
                      _game.endCut();
                    },
                    child: Semantics(
                      label: 'Dönerspieß. Nach unten ziehen, um zu schneiden.',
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
                  onEnter: (e) => _knifePosition.value =
                      e.localPosition + skewerZone.topLeft,
                  onHover: (e) => _knifePosition.value =
                      e.localPosition + skewerZone.topLeft,
                  onExit: (_) => _knifePosition.value = null,
                  child: const SizedBox.expand(),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: IgnorePointer(child: _counter()),
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: _hintVisible ? 1 : 0,
                        duration: const Duration(milliseconds: 600),
                        child: _hint(),
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: ListenableBuilder(
                      listenable: Listenable.merge([
                        _audio.muted,
                        _audio.started,
                      ]),
                      builder: (context, _) {
                        final enabled =
                            _audio.started.value && !_audio.muted.value;
                        return IconButton(
                          tooltip: enabled
                              ? 'Ton ausschalten'
                              : 'Ton einschalten',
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
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: _resetButton(),
                  ),
                ),
              ),
              Positioned.fill(child: KnifeCursor(position: _knifePosition)),
            ],
          );
        },
      ),
    );
  }

  Widget _counter() {
    return ValueListenableBuilder<bool>(
      valueListenable: _pop,
      builder: (context, pop, child) => AnimatedScale(
        scale: pop ? 1.12 : 1,
        duration: const Duration(milliseconds: 80),
        child: child,
      ),
      child: Container(
        key: _counterKey,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xE61B1512),
          border: Border.all(color: const Color(0xFFF0A23A), width: 2),
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x88000000),
              blurRadius: 20,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: ValueListenableBuilder<int>(
          valueListenable: _shown,
          builder: (context, n, _) => Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _nf.format(n),
                style: const TextStyle(
                  fontSize: 44,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFD38A),
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '€',
                style: const TextStyle(fontSize: 16, color: Color(0xFFF3E6D6)),
              ),
            ],
          ),
        ),
      ),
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
        'Zieh mit dem Finger von oben nach unten über den Spieß. '
        'Nur braunes Fleisch zählt. Jeder verkaufte Döner bringt 3 €. '
        'Frisch geschnittene Stellen müssen erst wieder braten.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15, height: 1.4, color: Colors.white),
      ),
    );
  }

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
                _resetArmed ? 'Wirklich?' : 'Neu starten',
                style: const TextStyle(fontSize: 14, color: Color(0xFFF3E6D6)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tausenderpunkte wie im Deutschen, ohne extra intl-Paket.
class _GermanNumber {
  const _GermanNumber();
  String format(int n) {
    final s = n.abs().toString();
    final b = StringBuffer(n < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }
}
