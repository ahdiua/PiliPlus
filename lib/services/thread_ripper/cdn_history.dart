import 'dart:math';

/// Memory-only hints for the current network. No paths, query strings or
/// credentials. A new network receives a fresh instance, so late requests
/// from a previous network cannot teach the new one.
class RipperCdnHistory {
  RipperCdnHistory({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static RipperCdnHistory current = RipperCdnHistory();
  static const ttl = Duration(minutes: 20);
  static const capacity = 64;
  final DateTime Function() _now;
  final _hosts = <String, _Host>{};

  _Host _touch(String host) {
    final now = _now();
    final old = _hosts.remove(host);
    if (_hosts.length >= capacity) _hosts.remove(_hosts.keys.first);
    final entry = old != null && now.difference(old.at) < ttl
        ? old
        : _Host(now);
    entry.at = now;
    return _hosts[host] = entry;
  }

  void success(String host, int bytes, Duration elapsed, double headMs) {
    if (bytes < 48 * 1024 || elapsed.inMicroseconds <= 0) return;
    final h = _touch(host);
    final speed = bytes * 1000000 / elapsed.inMicroseconds;
    final weight = h.bps == 0 ? 1.0 : .25;
    h.bps += (speed - h.bps) * weight;
    h.headMs += (headMs - h.headMs) * weight;
    h.reliability += (1 - h.reliability) * .25;
    h.lastSuccess = h.at;
  }

  void failure(String host, int status, {bool timeout = false}) {
    // A particular signature expiring says nothing about the host.
    if (status == 403 || status == 410) return;
    final h = _touch(host);
    h.reliability *= status == 412 || status == 429
        ? .25
        : timeout
        ? .5
        : .7;
  }

  // Expected throughput for a short startup range, discounted by reliability.
  double _score(String host, DateTime now) {
    final h = _hosts[host];
    if (h == null || now.difference(h.at) >= ttl) return 0;
    final success = h.lastSuccess;
    if (success == null ||
        now.difference(success) >= ttl ||
        h.reliability < .3) {
      return -1;
    }
    return h.reliability / max(.001, h.headMs / 1000 + 65536 / h.bps);
  }

  List<Uri> rank(Iterable<Uri> candidates) {
    final now = _now();
    final ranked =
        [
          for (final (index, uri) in candidates.indexed)
            (uri: uri, index: index, score: _score(uri.host, now)),
        ]..sort((a, b) {
          final delta = b.score.compareTo(a.score);
          return delta == 0 ? a.index.compareTo(b.index) : delta;
        });
    return [for (final item in ranked) item.uri];
  }
}

class _Host {
  _Host(this.at);
  DateTime at;
  DateTime? lastSuccess;
  double bps = 0;
  double headMs = 0;
  double reliability = 1;
}
