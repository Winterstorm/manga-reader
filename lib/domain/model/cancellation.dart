/// Cancellation that actually stops work.
///
/// FR-004 is specific: cancelling must stop the underlying work, not merely
/// discard its result. Dart has no ambient cancellation, so the contract
/// carries one explicitly and every implementor is obliged to honour it —
/// the HTTP client aborts its request, and the engine aborts its call.
class CancellationToken {
  bool _cancelled = false;
  final List<void Function()> _listeners = <void Function()>[];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) {
      return;
    }
    _cancelled = true;
    for (final void Function() listener in List<void Function()>.of(_listeners)) {
      listener();
    }
    _listeners.clear();
  }

  /// Registers work to abort. Fires immediately if already cancelled, so a
  /// late registration cannot leak a request that outlives its caller.
  void onCancel(void Function() listener) {
    if (_cancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }
}
