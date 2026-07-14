/// Immutable HLC timestamp used to order CRDT field updates.
///
/// Composed of a logical time in microseconds, a monotonic counter,
/// and a node identifier for tie-breaking.
class HlcTimestamp implements Comparable<HlcTimestamp> {
  final int logicalTimeUs;
  final int counter;
  final String nodeId;

  const HlcTimestamp(this.logicalTimeUs, this.counter, this.nodeId);

  static const zero = HlcTimestamp(0, 0, '');

  @override
  int compareTo(HlcTimestamp other) {
    final timeCmp = logicalTimeUs.compareTo(other.logicalTimeUs);
    if (timeCmp != 0) return timeCmp;
    final counterCmp = counter.compareTo(other.counter);
    if (counterCmp != 0) return counterCmp;
    return nodeId.compareTo(other.nodeId);
  }

  bool operator <(HlcTimestamp other) => compareTo(other) < 0;
  bool operator <=(HlcTimestamp other) => compareTo(other) <= 0;
  bool operator >(HlcTimestamp other) => compareTo(other) > 0;
  bool operator >=(HlcTimestamp other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HlcTimestamp &&
          logicalTimeUs == other.logicalTimeUs &&
          counter == other.counter &&
          nodeId == other.nodeId;

  @override
  int get hashCode => Object.hash(logicalTimeUs, counter, nodeId);

  @override
  String toString() => 'HlcTimestamp($logicalTimeUs:$counter@$nodeId)';
}
