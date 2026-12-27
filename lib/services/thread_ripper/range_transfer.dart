import 'dart:async';
import 'dart:io';

/// One HTTP attempt. A request can only be aborted until the response
/// headers arrive. After that we own the response stream and must cancel it,
/// even when the headers fail validation before we read a single byte.
class RangeTransfer {
  RangeTransfer({this.timeout = const Duration(seconds: 15)});

  final Duration timeout;
  static const _firstByte = Duration(milliseconds: 5500);
  static const _idle = Duration(seconds: 4);
  Completer<HttpClientRequest>? _connecting;
  HttpClientRequest? _request;
  StreamIterator<List<int>>? _body;
  Object? _failure;
  Future<void>? _cancelling;

  void cancel() => _stop(const HttpException('Download cancelled'));

  void _stop(Object error) {
    if (_failure != null) return;
    _failure = error;
    final pending = _connecting;
    if (pending != null && !pending.isCompleted) pending.completeError(error);
    _request?.abort(error);
    _cancelling = _body?.cancel();
  }

  void _check() {
    if (_failure case final error?) throw error;
  }

  Future<void> read(
    HttpClient client,
    Uri url, {
    required void Function(HttpHeaders) configure,
    required void Function(HttpClientResponse) validate,
    required void Function(List<int>) onData,
  }) async {
    _check();
    final deadline = Timer(timeout, () {
      _stop(TimeoutException('Range attempt timed out', timeout));
    });
    final head = Timer(_firstByte, () {
      _stop(TimeoutException('Range headers timed out', _firstByte));
    });
    HttpClientResponse? unread;
    try {
      // DNS or a connection can complete after a seek or header timeout.
      // Dispose a late socket without sending the obsolete request.
      final pending = _connecting = Completer<HttpClientRequest>();
      client
          .getUrl(url)
          .then(
            (request) {
              if (pending.isCompleted) {
                request.done.ignore();
                request.abort();
              } else {
                pending.complete(request);
              }
            },
            onError: (Object error, StackTrace stack) {
              if (!pending.isCompleted) pending.completeError(error, stack);
            },
          );
      final request = _request = await pending.future;
      _connecting = null;
      _check();
      configure(request.headers);
      final response = unread = await request.close();
      _request = null;
      head.cancel();
      _check();
      validate(response);

      final body = _body = StreamIterator(response.timeout(_idle));
      unread = null;
      while (await body.moveNext()) {
        _check();
        onData(body.current);
      }
      // Cancelling a pending moveNext completes it with false, just like EOF.
      _check();
    } finally {
      head.cancel();
      deadline.cancel();
      if (_request case final request?) {
        request.done.ignore();
        request.abort();
      }
      if (unread != null) {
        await unread.listen(null, onError: (Object _) {}).cancel();
      }
      await (_cancelling ?? _body?.cancel());
    }
  }
}
