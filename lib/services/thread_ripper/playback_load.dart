/// Only coalesce duplicate requests for the same selection. A newer
/// selection can start immediately, even while the old HTTP call is pending.
class PlaybackLoad<K extends Object> {
  ({K key, Object token})? _active;

  bool get busy => _active != null;

  void invalidate() => _active = null;

  Future<void> run(K key, Future<void> Function(bool Function()) load) async {
    if (_active?.key == key) return;
    final token = Object();
    _active = (key: key, token: token);
    bool current() => identical(_active?.token, token);
    try {
      await load(current);
    } finally {
      if (current()) _active = null;
    }
  }
}
