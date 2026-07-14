import '../hlc/hlc.dart';
import '../hlc/hlc_timestamp.dart';

/// Entry point for CRDT mutations. Holds a node identity and HLC clock.
///
/// Generated code creates typed `mutateX()` extension methods on this class
/// that use closures to capture multi-field mutations under a single HLC tick.
class CrdtContext {
  final String nodeId;
  final Hlc _clock;

  CrdtContext({required this.nodeId, Hlc? clock})
    : _clock = clock ?? Hlc(nodeId);

  /// Issues a new monotonically increasing timestamp.
  HlcTimestamp tick() => _clock.send();

  /// Advances the clock after receiving a remote timestamp.
  HlcTimestamp receive(HlcTimestamp remote) => _clock.receive(remote);
}
