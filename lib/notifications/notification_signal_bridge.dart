import 'dart:async';

import 'package:flutter_api_layer/api_layer.dart';

/// Turns realtime signals into one coalesced `refresh(announce: true)`.
///
/// The connect resync is skipped so the controller's initial load stays
/// quiet (`announce: false`). Later signals never pass the event payload
/// into ingest.
/// A delayed call the bridge can cancel. Production uses [Timer].
abstract interface class DelayHandle {
  void cancel();
}

class _TimerDelay implements DelayHandle {
  _TimerDelay(this._timer);

  final Timer _timer;

  @override
  void cancel() => _timer.cancel();
}

typedef DelayStarter = DelayHandle Function(
  Duration delay,
  void Function() callback,
);

class NotificationSignalBridge {
  NotificationSignalBridge({
    required this.refresh,
    this.wait = const Duration(milliseconds: 16),
    DelayStarter? startDelay,
  }) : _startDelay = startDelay ?? _timerDelay;

  final Future<void> Function() refresh;
  final Duration wait;
  final DelayStarter _startDelay;
  DelayHandle? _pending;
  var _skippedConnect = false;
  var _refreshing = false;
  var _dirty = false;
  var _generation = 0;
  int refreshCalls = 0;

  static DelayHandle _timerDelay(Duration delay, void Function() callback) {
    return _TimerDelay(Timer(delay, callback));
  }

  void onSignal(RealtimeSignal signal) {
    if (signal.fullResync && !_skippedConnect) {
      _skippedConnect = true;
      return;
    }
    _dirty = true;
    _schedule();
  }

  void _schedule() {
    if (_pending != null || _refreshing || !_dirty) return;
    final generation = _generation;
    _pending = _startDelay(wait, () {
      _pending = null;
      if (generation == _generation) unawaited(_flush(generation));
    });
  }

  Future<void> _flush(int generation) async {
    _dirty = false;
    _refreshing = true;
    refreshCalls++;
    try {
      await refresh();
    } finally {
      if (generation == _generation) {
        _refreshing = false;
        _schedule();
      }
    }
  }

  void stop() {
    _generation++;
    _dirty = false;
    _refreshing = false;
    _pending?.cancel();
    _pending = null;
  }

  void reset() {
    stop();
    _skippedConnect = false;
  }
}
