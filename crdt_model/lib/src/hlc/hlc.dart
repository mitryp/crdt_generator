import 'hlc_timestamp.dart';

/// Mutable Hybrid Logical Clock for a single node.
///
/// Provides monotonically increasing timestamps that combine physical time
/// with a logical counter. Used to timestamp CRDT field mutations.
class Hlc {
  final String nodeId;

  int _logicalTimeUs;
  int _counter;

  /// Allows injecting a custom physical clock for testing.
  final int Function() _nowUs;

  Hlc(this.nodeId, {int Function()? nowUs})
    : _logicalTimeUs = 0,
      _counter = 0,
      _nowUs = nowUs ?? _defaultNowUs;

  static int _defaultNowUs() => DateTime.now().microsecondsSinceEpoch;

  /// Returns the current timestamp without advancing the clock.
  HlcTimestamp get now => HlcTimestamp(_logicalTimeUs, _counter, nodeId);

  /// Issues a new timestamp for a local event.
  HlcTimestamp send() {
    final physicalUs = _nowUs();

    if (physicalUs > _logicalTimeUs) {
      _logicalTimeUs = physicalUs;
      _counter = 0;
    } else {
      _counter++;
    }

    return HlcTimestamp(_logicalTimeUs, _counter, nodeId);
  }

  /// Advances the clock after receiving a remote timestamp.
  HlcTimestamp receive(HlcTimestamp remote) {
    final physicalUs = _nowUs();

    if (physicalUs > _logicalTimeUs && physicalUs > remote.logicalTimeUs) {
      _logicalTimeUs = physicalUs;
      _counter = 0;
    } else if (remote.logicalTimeUs > _logicalTimeUs) {
      _logicalTimeUs = remote.logicalTimeUs;
      _counter = remote.counter + 1;
    } else if (_logicalTimeUs == remote.logicalTimeUs) {
      _counter = (_counter > remote.counter ? _counter : remote.counter) + 1;
    } else {
      // local logical time is ahead
      _counter++;
    }

    return HlcTimestamp(_logicalTimeUs, _counter, nodeId);
  }
}
