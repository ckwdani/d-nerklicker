import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'game_state.dart';
import 'audio_pitch_stub.dart'
    if (dart.library.js_interop) 'audio_pitch_web.dart';

@visibleForTesting
abstract interface class GameAudioVoice {
  Stream<void> get completed;
  Future<void> prepare(
    String asset, {
    required bool loop,
    required double volume,
  });
  Future<void> volume(double value);
  Future<void> seek(Duration position);
  Future<void> rate(double value);
  Future<void> resume();
  Future<void> pause();
  Future<void> stop();
  Future<void> dispose();
}

class _PlayerVoice implements GameAudioVoice {
  static Future<AssetManifest>? _manifest;
  final AudioPlayer _player = AudioPlayer();
  @override
  Stream<void> get completed => _player.onPlayerComplete;
  @override
  Future<void> prepare(
    String asset, {
    required bool loop,
    required double volume,
  }) async {
    final manifest = await (_manifest ??= AssetManifest.loadFromAssetBundle(
      rootBundle,
    ));
    if (!manifest.listAssets().contains('assets/$asset')) {
      throw StateError('Audio asset is not bundled: assets/$asset');
    }
    await _player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
    await _player.setVolume(volume);
    await _player.setSource(AssetSource(asset));
  }

  @override
  Future<void> volume(double value) => _player.setVolume(value);
  @override
  Future<void> seek(Duration position) => _player.seek(position);
  @override
  Future<void> rate(double value) async {
    disablePitchCorrection(_player.playerId);
    await _player.setPlaybackRate(value);
  }

  @override
  Future<void> resume() => _player.resume();
  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> stop() => _player.stop();
  @override
  Future<void> dispose() => _player.dispose();
}

/// Linear bus gains, with headroom even when every voice peaks together.
class AudioMix {
  const AudioMix({
    this.ambience = .063,
    this.cutting = .25,
    this.customer = .398,
    this.ui = .12,
    this.fly = .025,
    this.cuttingPitch = 1,
    this.cuttingPitchVariation = .035,
    this.pitchVariation = .05,
    this.activation = .04,
    this.deactivation = .08,
    this.cuttingHold = .12,
    this.reactionCooldown = 2.5,
    this.positiveProbability = .25,
    this.extraProbability = .75,
    this.duck = .65,
  });
  final double ambience, cutting, customer, ui, fly;
  final double cuttingPitch,
      cuttingPitchVariation,
      pitchVariation,
      activation,
      deactivation,
      cuttingHold;
  final double reactionCooldown, positiveProbability, extraProbability, duck;
}

/// Fixed voices, independent asset failures, and latest-state (never per-frame
/// queued) mixing. All production recordings are bundled; failures are nonfatal.
class GameAudio {
  GameAudio()
    : this.withVoices(
        _PlayerVoice(),
        _PlayerVoice(),
        _PlayerVoice(),
        _PlayerVoice(),
        reaction: _PlayerVoice(),
      );

  @visibleForTesting
  GameAudio.withVoices(
    this._grill,
    this._register,
    this._fly,
    this._knife, {
    GameAudioVoice? reaction,
    Random? random,
    this.mix = const AudioMix(),
  }) : _reaction = reaction,
       _random = random ?? Random() {
    muted.addListener(_muteChanged);
    _cutPitch = mix.cuttingPitch;
    for (final loop in [_grill, _knife]) {
      _subscriptions.add(
        loop.completed.listen(
          (_) {},
          onError: (Object error) {
            _available.remove(loop);
            _playing.remove(loop);
            _log(error);
          },
        ),
      );
    }
    _subscriptions.add(
      _register.completed.listen(
        (_) => _saleBusy = false,
        onError: (Object error) {
          _saleBusy = false;
          _log(error);
        },
      ),
    );
    _subscriptions.add(
      _fly.completed.listen(
        (_) => _flyBusy = false,
        onError: (Object error) {
          _flyBusy = false;
          _log(error);
        },
      ),
    );
    if (reaction != null) {
      _subscriptions.add(
        reaction.completed.listen(
          (_) {
            _reactionBusy = false;
            _scheduleSync();
          },
          onError: (Object error) {
            _reactionBusy = false;
            _log(error);
          },
        ),
      );
    }
    _ready = _prepare();
  }

  final GameAudioVoice _grill, _register, _fly, _knife;
  final GameAudioVoice? _reaction;
  final AudioMix mix;
  final Random _random;
  final muted = ValueNotifier(false), started = ValueNotifier(false);
  final _available = <GameAudioVoice>{};
  final _playing = <GameAudioVoice>{};
  final _loopGains = <GameAudioVoice, double>{};
  final _loopRates = <GameAudioVoice, double>{};
  final _subscriptions = <StreamSubscription<void>>[];
  late final Future<void> _ready;
  Future<void> _tail = Future.value();
  Future<void>? _unlocking, _disposing;
  bool _active = true, _unlocked = false, _disposed = false;
  bool _syncQueued = false, _saleBusy = false, _flyBusy = false;
  bool _syncAgain = false;
  bool _reactionBusy = false, _knifeVisible = false;
  bool _flyEnabled = true;
  bool _freshCut = false;
  double _cutLeft = 0, _envelope = 0, _duck = 1, _cutPitch = 1;
  double _reactionCooldown = 0,
      _reactionLeft = 0,
      _saleCooldown = 0,
      _flyIn = 10;
  int _epoch = 0;
  String? _reactionAsset;
  bool get _audible => !_disposed && _active && !muted.value;
  bool get _canPlay => _audible && _unlocked;
  List<GameAudioVoice> get _voices => [
    _grill,
    _register,
    _fly,
    _knife,
    ?_reaction,
  ];
  void _log(Object error) => debugPrint('GameAudio: $error');

  Future<void> _loadVoice(GameAudioVoice voice, String asset, bool loop) async {
    try {
      await voice.prepare(asset, loop: loop, volume: 0);
      _available.add(voice);
    } catch (error) {
      _log('Missing/unavailable $asset: $error');
    }
  }

  Future<void> _prepare() => Future.wait([
    _loadVoice(_grill, 'audio/grill_ambient.wav', true),
    _loadVoice(_knife, 'audio/knife_cutting.wav', true),
    _loadVoice(_register, 'audio/sale.wav', false),
    _loadVoice(_fly, 'audio/fly.wav', false),
    if (_reaction != null)
      _loadVoice(_reaction, 'audio/customer_positive.wav', false),
  ]);

  Future<void> _enqueue(Future<void> Function() action) {
    _tail = _tail.then((_) => action()).catchError(_log);
    return _tail;
  }

  /// Must be called from a user gesture for browser autoplay policy.
  Future<void> unlock() {
    if (!_audible || _unlocked) return Future.value();
    return _unlocking ??= _enqueue(() async {
      await _ready;
      if (!_audible || _available.isEmpty) return;
      try {
        // Each player has its own browser context. Prime silently once.
        await Future.wait(_available.map((voice) => voice.resume()));
        await Future.wait(_available.map((voice) => voice.pause()));
        if (!_audible) return;
        _unlocked = true;
        started.value = true;
        _scheduleSync();
      } catch (error) {
        await _silence();
        _log(error);
      }
    }).whenComplete(() => _unlocking = null);
  }

  /// Visibility gates cutting sound, but a manual knife has no idle motor.
  void knifeVisible(bool visible) {
    if (_disposed || _knifeVisible == visible) return;
    _knifeVisible = visible;
    if (!visible) {
      _cutLeft = 0;
      _freshCut = false;
    }
    _scheduleSync();
  }

  /// Valid movement renews one loop, never a separate sound for each slice.
  void shave(bool cutting) {
    if (_disposed) return;
    final active = cutting && _audible && _knifeVisible;
    if (active && _cutLeft <= 0 && _envelope == 0) {
      _cutPitch =
          mix.cuttingPitch *
          (1 + (_random.nextDouble() * 2 - 1) * mix.cuttingPitchVariation);
    }
    _cutLeft = active ? mix.cuttingHold : 0;
    _freshCut = active;
  }

  /// Renovated shops no longer have a fly, including its occasional buzz.
  void setFlyEnabled(bool enabled) {
    if (_disposed || _flyEnabled == enabled) return;
    _flyEnabled = enabled;
    if (!enabled) {
      _flyBusy = false;
      unawaited(
        _enqueue(() async {
          if (!_flyEnabled) {
            await _fly.volume(0);
            await _fly.pause();
          }
        }),
      );
    }
  }

  void sale() {
    if (!_canPlay ||
        _saleBusy ||
        _saleCooldown > 0 ||
        !_available.contains(_register)) {
      return;
    }
    _saleBusy = true;
    _saleCooldown = .2;
    final epoch = _epoch;
    unawaited(
      _enqueue(() async {
        if (!_canPlay || epoch != _epoch) return;
        try {
          await _register.stop();
          await _register.volume(mix.ui * _duck);
          if (_canPlay && epoch == _epoch) await _register.resume();
        } catch (error) {
          _saleBusy = false;
          _log(error);
        }
      }),
    );
  }

  void portion(PortionOutcome outcome) {
    final voice = _reaction;
    if (!_canPlay || voice == null || _reactionBusy || _reactionCooldown > 0) {
      return;
    }
    final probability = switch (outcome) {
      PortionOutcome.raw => 1.0,
      PortionOutcome.fresh => mix.positiveProbability,
      PortionOutcome.extra => mix.extraProbability,
    };
    if (_random.nextDouble() >= probability) return;
    _reactionBusy = true;
    _reactionCooldown = mix.reactionCooldown;
    _reactionLeft = 1.5; // Safety release if a backend omits completion.
    final epoch = _epoch;
    final asset = outcome == PortionOutcome.raw
        ? 'audio/customer_negative.wav'
        : 'audio/customer_positive.wav';
    final pitch = 1 + (_random.nextDouble() * 2 - 1) * mix.pitchVariation;
    unawaited(
      _enqueue(() async {
        try {
          if (!_canPlay || epoch != _epoch) return;
          await voice.stop();
          if (_reactionAsset != asset) {
            await voice.prepare(asset, loop: false, volume: 0);
            _reactionAsset = asset;
          }
          await voice.rate(
            outcome == PortionOutcome.extra ? pitch * 1.02 : pitch,
          );
          await voice.volume(
            mix.customer * (outcome == PortionOutcome.extra ? 1 : .9),
          );
          if (_canPlay && epoch == _epoch) await voice.resume();
        } catch (error) {
          _reactionBusy = false;
          _log(error);
        }
      }),
    );
  }

  double _approach(double value, double target, double step) =>
      value < target ? min(target, value + step) : max(target, value - step);

  void update(double dt) {
    if (_disposed || !dt.isFinite || dt <= 0) return;
    // A new pointer pulse happened after the preceding frame, not a whole dt
    // ago. Keep its feedback even on a slow frame; discard background jumps.
    final cutting = _cutLeft > 0 && (dt < _cutLeft || (_freshCut && dt <= .25));
    _freshCut = false;
    _cutLeft = max(0, _cutLeft - dt);
    dt = min(dt, .25);
    final active = _canPlay && _knifeVisible && cutting;
    _envelope = _approach(
      _envelope,
      active ? 1 : 0,
      dt / max(.001, active ? mix.activation : mix.deactivation),
    );
    _duck = _approach(_duck, _reactionBusy ? mix.duck : 1, dt / .12);
    _reactionCooldown = max(0, _reactionCooldown - dt);
    _saleCooldown = max(0, _saleCooldown - dt);
    _reactionLeft = max(0, _reactionLeft - dt);
    if (_reactionBusy && _reactionLeft == 0) {
      _reactionBusy = false;
      unawaited(
        _enqueue(() async {
          await _reaction?.stop();
        }),
      );
    }
    if (_canPlay && _flyEnabled) {
      _flyIn -= dt;
      if (_flyIn <= 0 && !_flyBusy && _available.contains(_fly)) {
        _flyBusy = true;
        _flyIn = 14 + _random.nextDouble() * 18;
        final epoch = _epoch;
        unawaited(
          _enqueue(() async {
            if (!_canPlay || !_flyEnabled || epoch != _epoch) return;
            try {
              await _fly.stop();
              await _fly.volume(mix.fly * _duck);
              if (_canPlay && _flyEnabled && epoch == _epoch) {
                await _fly.resume();
              }
            } catch (error) {
              _flyBusy = false;
              _log(error);
            }
          }),
        );
      }
    }
    if (_unlocked) _scheduleSync();
  }

  Future<void> _loop(
    GameAudioVoice voice,
    bool wanted,
    double gain, {
    double? rate,
  }) async {
    if (!_available.contains(voice)) return;
    final epoch = _epoch;
    final volume = _canPlay ? gain.clamp(0.0, 1.0) : 0.0;
    if (_loopGains[voice] != volume) {
      await voice.volume(volume);
      _loopGains[voice] = volume;
    }
    if (rate != null && _loopRates[voice] != rate) {
      await voice.rate(rate);
      _loopRates[voice] = rate;
    }
    if (_canPlay && wanted) {
      if (_playing.add(voice)) {
        try {
          await voice.resume();
        } catch (error) {
          _playing.remove(voice);
          rethrow;
        }
      }
      if (!_canPlay || epoch != _epoch) {
        await voice.volume(0);
        _loopGains.remove(voice);
        await voice.pause();
        _playing.remove(voice);
      }
    } else if (_playing.remove(voice)) {
      await voice.pause();
    }
  }

  void _scheduleSync() {
    if (_disposed) return;
    if (_syncQueued) {
      _syncAgain = true;
      return;
    }
    _syncQueued = true;
    _syncAgain = false;
    unawaited(
      _enqueue(() async {
        try {
          await _ready;
          if (!_canPlay) {
            await _silence();
            return;
          }
          await _loop(_grill, true, mix.ambience * _duck);
          await _loop(
            _knife,
            _envelope > 0,
            _envelope * mix.cutting * _duck,
            rate: _cutPitch,
          );
          if (_available.contains(_register)) {
            await _register.volume(mix.ui * _duck);
          }
          if (_available.contains(_fly)) {
            await _fly.volume(_flyEnabled ? mix.fly * _duck : 0);
          }
        } finally {
          _syncQueued = false;
          // One latest-state follow-up, not a queue of obsolete frame mixes.
          if (_syncAgain) _scheduleSync();
        }
      }),
    );
  }

  void setActive(bool active) {
    if (_disposed || _active == active) return;
    _active = active;
    if (!active) reset();
    _scheduleSync();
  }

  void toggleMute() {
    if (_disposed) return;
    muted.value = !muted.value;
  }

  void _muteChanged() {
    if (muted.value) reset();
    _scheduleSync();
  }

  /// Invalidate pending outcomes across resets, mute, and lifecycle changes.
  void reset() {
    if (_disposed) return;
    _epoch++;
    _cutLeft = _envelope = 0;
    _freshCut = false;
    _reactionCooldown = _reactionLeft = _saleCooldown = 0;
    _saleBusy = _flyBusy = _reactionBusy = false;
    _flyIn = 10;
    unawaited(_enqueue(_silence));
    _scheduleSync();
  }

  Future<void> _silence() async {
    for (final voice in _voices) {
      try {
        await voice.volume(0);
        await voice.pause();
      } catch (error) {
        _log(error);
      }
    }
    _playing.clear();
    _loopGains.clear();
    _loopRates.clear();
  }

  Future<void> dispose() {
    if (_disposing != null) return _disposing!;
    _disposed = true;
    _epoch++;
    muted.removeListener(_muteChanged);
    return _disposing = _enqueue(() async {
      await _ready;
      await _silence();
      for (final subscription in _subscriptions) {
        await subscription.cancel();
      }
      for (final voice in _voices) {
        try {
          await voice.dispose();
        } catch (error) {
          _log(error);
        }
      }
      muted.dispose();
      started.dispose();
    });
  }
}
