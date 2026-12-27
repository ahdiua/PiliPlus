import 'dart:async';
import 'dart:io';

import 'package:PiliPlus/services/thread_ripper/range_transfer.dart';

/// Small, bounded probes select one URL; playback itself remains a direct read.
class DirectCdnSelector {
  DirectCdnSelector({
    required this.userAgent,
    this.sampleBytes = 128 * 1024,
    this.timeout = const Duration(milliseconds: 1200),
    this.cacheTtl = const Duration(minutes: 2),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final String userAgent;
  final int sampleBytes;
  final Duration timeout;
  final Duration cacheTtl;
  final DateTime Function() _now;
  final _cache = <String, ({String authority, DateTime at})>{};
  HttpClient? _client;
  int _generation = 0;
  // The player (and its selector) is recreated when leaving the video page.
  static int _nextCandidate = 0;

  void cancel() {
    _generation++;
    _client?.close(force: true);
    _client = null;
  }

  void clear() {
    cancel();
    _cache.clear();
  }

  Future<String> select(Iterable<String> candidates, String fallback) async {
    cancel();
    final generation = _generation;
    final distinctHosts = <String>{};
    final pool = candidates
        .map(Uri.parse)
        .where((u) => distinctHosts.add(u.authority))
        .toList();
    if (pool.isEmpty) return fallback;
    _cache.removeWhere((_, v) => _now().difference(v.at) >= cacheTtl);
    final key = pool.map((u) => '${u.authority}${u.path}').join('|');
    final cached = _cache[key];
    if (cached != null) {
      // Use the current signature, never a cached signed URL.
      return pool.firstWhere((u) => u.authority == cached.authority).toString();
    }

    // Keep the saved CDN in the sample and rotate the other three slots
    // on cache misses so the tail of a region's list also gets measured.
    final urls = pool.length <= 4
        ? pool
        : [
            pool.first,
            for (var i = 0; i < 3; i++)
              pool[1 + (_nextCandidate + i) % (pool.length - 1)],
          ];
    if (pool.length > 4) {
      _nextCandidate = (_nextCandidate + 3) % (pool.length - 1);
    }

    final client = HttpClient()
      ..autoUncompress = false
      ..connectionTimeout = timeout;
    _client = client;
    final successful = <({Uri url, double speed})>[];
    var next = 0;
    var finished = false;
    Future<void> worker() async {
      while (!finished && next < urls.length && generation == _generation) {
        final url = urls[next++];
        try {
          final speed = await _probe(client, url);
          if (!finished && generation == _generation) {
            successful.add((url: url, speed: speed));
          }
        } catch (_) {
          // A failed or invalid candidate must not replace the manual URL.
        }
      }
    }

    try {
      await Future.wait([worker(), worker()]).timeout(timeout);
    } catch (_) {
      // The entire selection has a deadline, including queued probes.
    } finally {
      finished = true;
      client.close(force: true);
      if (identical(_client, client)) _client = null;
    }
    if (generation != _generation || successful.isEmpty) return fallback;
    successful.sort((a, b) => b.speed.compareTo(a.speed));
    final winner = successful.first.url;
    if (_cache.length >= 64) _cache.remove(_cache.keys.first);
    _cache[key] = (authority: winner.authority, at: _now());
    return winner.toString();
  }

  Future<double> _probe(HttpClient client, Uri url) async {
    final clock = Stopwatch()..start();
    var expected = 0;
    var received = 0;
    await RangeTransfer(timeout: timeout).read(
      client,
      url,
      configure: (headers) {
        headers
          ..set(HttpHeaders.rangeHeader, 'bytes=0-${sampleBytes - 1}')
          ..set(HttpHeaders.acceptEncodingHeader, 'identity')
          ..set(HttpHeaders.userAgentHeader, userAgent)
          ..set(HttpHeaders.refererHeader, 'https://www.bilibili.com/');
      },
      validate: (response) {
        final match = RegExp(r'^bytes 0-(\d+)/(\d+)$').firstMatch(
          response.headers.value(HttpHeaders.contentRangeHeader) ?? '',
        );
        if (response.statusCode != 206 || match == null) {
          throw const HttpException('Invalid probe range');
        }
        final total = int.parse(match[2]!);
        expected = total < sampleBytes ? total : sampleBytes;
        if (expected <= 0 || int.parse(match[1]!) != expected - 1) {
          throw const HttpException('Invalid probe length');
        }
      },
      onData: (bytes) {
        received += bytes.length;
        if (received > expected) throw const HttpException('Oversized probe');
      },
    );
    if (received != expected) throw const HttpException('Truncated probe');
    return received * 1000000 / clock.elapsedMicroseconds.clamp(1, 1 << 62);
  }
}
