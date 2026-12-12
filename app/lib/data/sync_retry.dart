/// One instance per worker. Success and session changes reset the delay.
class SyncRetry {
  static const _seconds = [2, 4, 8, 16, 32, 60];
  int _index = 0;

  Duration next() {
    final delay = Duration(seconds: _seconds[_index]);
    if (_index < _seconds.length - 1) _index++;
    return delay;
  }

  void reset() => _index = 0;
}
