import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// One fixed voice, also injectable so overlap and lifecycle need no platform.
@visibleForTesting
abstract interface class GameAudioVoice {
  Stream<void> get completed;
  Future<void> prepare(
    String asset, {
    required bool loop,
    required double volume,
  });
  Future<void> volume(double value);
  Future<void> resume();
  Future<void> pause();
  Future<void> stop();
  Future<void> dispose();
}

class _PlayerVoice implements GameAudioVoice {
  final AudioPlayer _player = AudioPlayer();

  @override
  Stream<void> get completed => _player.onPlayerComplete;

  @override
  Future<void> prepare(
    String asset, {
    required bool loop,
    required double volume,
  }) async {
    // Drop a failed media element as well as its cached playback position.
    await _player.release();
    await _player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
    await _player.setVolume(volume);
    await _player.setSource(AssetSource(asset));
  }

  @override
  Future<void> volume(double value) => _player.setVolume(value);
  @override
  Future<void> resume() => _player.resume();
  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> stop() => _player.stop();
  @override
  Future<void> dispose() => _player.dispose();
}

/// Three bounded voices: one grill loop, one register, and one occasional fly.
///
/// Call [unlock] directly in a pointer/key/sound-button handler, not at startup.
/// Feed [update] elapsed seconds. Rapid sales coalesce into the already-playing
/// register cue rather than queueing an ever-growing backlog of stale sounds.
class GameAudio {
  GameAudio() : this.withVoices(_PlayerVoice(), _PlayerVoice(), _PlayerVoice());

  @visibleForTesting
  GameAudio.withVoices(this._grill, this._register, this._fly, {Random? random})
    : _random = random ?? Random() {
    muted.addListener(_scheduleSync);
    _subscriptions.add(
      _register.completed.listen((_) {
        _saleBusy = false;
        _saleCooldown = .12;
      }, onError: _streamError),
    );
    _subscriptions.add(
      _fly.completed.listen((_) {
        _flyBusy = false;
        _flyIn = _nextFly();
      }, onError: _streamError),
    );
    // Load, but never play, before the first gesture. Keep one-shot players
    // silent until that gesture primes their individual browser AudioContexts.
    _ready = _prepare();
  }

  final GameAudioVoice _grill;
  final GameAudioVoice _register;
  final GameAudioVoice _fly;
  final Random _random;
  final ValueNotifier<bool> muted = ValueNotifier(false);
  final ValueNotifier<bool> started = ValueNotifier(false);
  final List<StreamSubscription<void>> _subscriptions = [];
  late final Future<void> _ready;
  Future<void> _tail = Future.value();
  Future<void>? _unlocking;
  Future<void>? _disposing;
  Object? _loadError;
  bool _active = true;
  bool _unlocked = false;
  bool _disposed = false;
  bool _loopPlaying = false;
  bool _saleBusy = false;
  bool _flyBusy = false;
  bool _syncQueued = false;
  double _saleCooldown = 0;
  double _flyIn = 10;

  bool get _audible => !_disposed && _active && !muted.value;
  bool get _canPlay => _audible && _unlocked;
  double _nextFly() => 14 + _random.nextDouble() * 18;

  void _log(Object error) => debugPrint('GameAudio: $error');
  void _streamError(Object error) => _log(error);

  Future<void> _prepare() async {
    _loadError = null;
    try {
      await Future.wait([
        _grill.prepare('audio/grill.wav', loop: true, volume: .65),
        _register.prepare('audio/sale.wav', loop: false, volume: 0),
        _fly.prepare('audio/fly.wav', loop: false, volume: 0),
      ]);
    } catch (error) {
      _loadError = error;
      _log(error);
    }
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final operation = _tail.then((_) => action());
    _tail = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {
        _log(error);
      },
    );
    return _tail;
  }

  /// Idempotent while pending; blocked playback may be retried by another tap.
  /// Failures are non-fatal: gameplay must remain usable without audio hardware.
  Future<void> unlock() {
    if (!_audible || _unlocked) return Future.value();
    return _unlocking ??= _enqueue(() async {
      try {
        await _ready;
        // A missing/temporarily unavailable asset must not poison the session.
        if (_audible && _loadError != null) await _prepare();
        if (!_audible || _loadError != null) return;
        // audioplayers_web resumes each suspended AudioContext on resume().
        // Prime all three from this gesture, not on a later scheduled fly/sale.
        await Future.wait([_grill.resume(), _register.resume(), _fly.resume()]);
        await Future.wait([_register.stop(), _fly.stop()]);
        if (!_audible) {
          await _grill.pause();
          return;
        }
        await Future.wait([_register.volume(.8), _fly.volume(.35)]);
        if (!_audible) {
          await _silence();
          return;
        }
        _unlocked = true;
        _loopPlaying = true;
        started.value = true;
      } catch (error) {
        _unlocked = false;
        _loopPlaying = false;
        if (!_disposed) started.value = false;
        await _silence();
        _log(error);
      }
    }).whenComplete(() => _unlocking = null);
  }

  /// One voice only. Sales during the same cue are intentionally coalesced.
  void sale() {
    if (!_canPlay || _saleBusy || _saleCooldown > 0) return;
    _saleBusy = true;
    unawaited(
      _enqueue(() async {
        if (!_canPlay) {
          _saleBusy = false;
          return;
        }
        try {
          await _register.stop();
          if (_canPlay) await _register.resume();
        } catch (error) {
          _saleBusy = false;
          _log(error);
        }
      }),
    );
  }

  void update(double dt) {
    if (!_canPlay || !dt.isFinite || dt <= 0) return;
    // Never catch up a background-tab time jump with a burst of flies.
    dt = min(dt, .25);
    _saleCooldown = max(0, _saleCooldown - dt);
    if (_flyBusy) return;
    _flyIn -= dt;
    if (_flyIn > 0) return;
    _flyBusy = true;
    unawaited(
      _enqueue(() async {
        if (!_canPlay) {
          _flyBusy = false;
          return;
        }
        try {
          await _fly.stop();
          if (_canPlay) await _fly.resume();
        } catch (error) {
          _flyBusy = false;
          _flyIn = _nextFly();
          _log(error);
        }
      }),
    );
  }

  void setActive(bool active) {
    if (_disposed || _active == active) return;
    _active = active;
    _scheduleSync();
  }

  void toggleMute() {
    if (!_disposed) muted.value = !muted.value;
  }

  void _scheduleSync() {
    if (_disposed || _syncQueued) return;
    _syncQueued = true;
    unawaited(
      _enqueue(() async {
        _syncQueued = false;
        await _ready;
        if (!_canPlay) {
          await _silence();
        } else if (!_loopPlaying) {
          await _grill.resume();
          _loopPlaying = true;
        }
      }),
    );
  }

  Future<void> _silence() async {
    // Try every player even if one backend has failed.
    for (final action in [_grill.pause, _register.stop, _fly.stop]) {
      try {
        await action();
      } catch (error) {
        _log(error);
      }
    }
    _loopPlaying = false;
    _saleBusy = false;
    _flyBusy = false;
    _saleCooldown = 0;
    _flyIn = _nextFly();
  }

  Future<void> dispose() {
    if (_disposing != null) return _disposing!;
    _disposed = true;
    muted.removeListener(_scheduleSync);
    return _disposing = _enqueue(() async {
      await _ready;
      await _silence();
      for (final subscription in _subscriptions) {
        await subscription.cancel();
      }
      for (final voice in [_grill, _register, _fly]) {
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
