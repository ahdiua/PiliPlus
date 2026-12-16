import 'dart:math';

typedef RipperNodeStats = ({String host, int active, double bytesPerSecond});

typedef RipperStats = ({
  List<RipperNodeStats> nodes,
  int active,
  int limit,
  int candidates,
  int successful,
  double bytesPerSecond,
  double duplicateRatio,
  int videoBitrate,
  double ahead,
  int pieceBytes,
});

/// Two one-second buckets per host. Sampling only when the info panel
/// requests it avoids a timer and any UI rebuilds during normal playback.
class RipperNodeMeter {
  int active = 0;
  bool successful = false;
  int _second = -1;
  int _previous = 0;
  int _current = 0;

  void add(int bytes, int nowMs) {
    final second = nowMs ~/ 1000;
    if (_second != second) {
      _previous = second == _second + 1 ? _current : 0;
      _current = 0;
      _second = second;
    }
    _current += bytes;
  }

  double speed(int nowMs) {
    add(0, nowMs);
    if (nowMs < 1000) return _current * 1000 / max(1, nowMs);
    return _current + _previous * (1 - (nowMs % 1000) / 1000);
  }
}
