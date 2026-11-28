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
  final _pop = ValueNotifier<bool>(false);
  final _stats = ValueNotifier<int>(0);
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
      money: save.money,
      satisfaction: save.satisfaction,
      meatLeft: save.meatLeft,
      stock: save.stock,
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
        owned: _game.owned,
        money: _game.money,
        satisfaction: _game.satisfaction,
        meatLeft: _game.meatLeft,
        stock: _game.stock,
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
        valueListenable: _stats,
        builder: (context, _, _) {
          final sat = _game.effectiveSatisfaction;
          final cap =
              _game.config.maxSatisfaction + _game.config.satisfactionBonus;
          final rel = cap > 0 ? (sat / cap).clamp(0.0, 1.0) : 0.0;
          final satColor = Color.lerp(
            const Color(0xFFE5533D),
            const Color(0xFF7BD35A),
            rel,
          )!;
          final satIcon = rel >= 0.66
              ? Icons.sentiment_very_satisfied
              : rel >= 0.33
              ? Icons.sentiment_neutral
              : Icons.sentiment_very_dissatisfied;
          return IntrinsicHeight(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _topStat(
                  key: const ValueKey('satisfaction'),
                  icon: satIcon,
                  iconColor: satColor,
                  value: _oneDecimal(sat),
                  label: 'Zufriedenheit / ${_oneDecimal(cap)}',
                  bar: rel,
                  barColor: satColor,
                ),
                _divider(),
                _topStat(
                  key: const ValueKey('money'),
                  icon: Icons.euro,
                  iconColor: const Color(0xFFFFD38A),
                  value: formatEuro(_game.money).replaceAll(' €', ''),
                  label: 'Kasse',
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
                      value: _nf.format(_game.stock),
                      label: 'Dürüm da',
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
          tooltip: enabled ? 'Ton ausschalten' : 'Ton einschalten',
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
      builder: (context, _, _) => Wrap(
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
              label: 'Spieß ${(_game.meatLeft * 100).ceil()} %',
              bar: _game.meatLeft,
              barColor: const Color(0xFFC98A4B),
            ),
          ),
          _soundButton(),
          _resetButton(),
        ],
      ),
    );
  }

  Widget _chip({
    required Key key,
    required IconData icon,
    required Color iconColor,
    required String label,
    double? bar,
    Color? barColor,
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
              width: 86,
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

  /// Leerer Spieß: neuen kaufen.
  Widget _newSpitOverlay() {
    return ValueListenableBuilder<int>(
      valueListenable: _stats,
      builder: (context, _, _) {
        if (!_game.spitEmpty) return const SizedBox.shrink();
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
                    'Der Spieß ist leer!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFFFD38A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    enough
                        ? 'Ein neuer Spieß kostet ${formatEuro(cost)}.'
                        : 'Ein neuer Spieß kostet ${formatEuro(cost)}. '
                              'Das Geld reicht nicht, der Lieferant nimmt '
                              'deine ganze Kasse.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: Color(0xFFF3E6D6),
                    ),
                  ),
                  const SizedBox(height: 12),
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
                      'Neuer Spieß (${formatEuro(enough ? cost : _game.money)})',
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
        'Zieh mit dem Finger von oben nach unten über den Spieß. '
        'Nur braunes Fleisch zählt. Fertige Dürüm warten auf Kunden. '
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

String _oneDecimal(double v) {
  final r = (v * 10).round() / 10;
  return r == r.roundToDouble()
      ? r.toInt().toString()
      : r.toStringAsFixed(1).replaceAll('.', ',');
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
