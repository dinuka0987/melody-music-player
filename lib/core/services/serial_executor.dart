/// Serializes decoder/queue edits while preserving each caller's result.
/// A failed operation does not prevent later requests from running.
class SerialExecutor {
  Future<void> _tail = Future<void>.value();
  Future<T> run<T>(Future<T> Function() operation) {
    final next = _tail.then((_) => operation());
    _tail = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return next;
  }

  Future<void> get idle => _tail;
}
