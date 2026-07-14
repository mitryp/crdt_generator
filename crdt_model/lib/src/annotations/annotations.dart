/// Marks a class for CRDT code generation.
///
/// The generator creates a `$CrdtX` wrapper with merge, serialization,
/// and mutation support.
class CrdtModel {
  const CrdtModel();
}

/// Convenience constant for `@CrdtModel()`.
const crdtModel = CrdtModel();

/// Marks a field as the record's identity. Exactly one non-nullable
/// field per `@CrdtModel` class must carry this annotation.
class CrdtId {
  const CrdtId();
}

/// Convenience constant for `@CrdtId()`.
const crdtId = CrdtId();

/// Marks a field as a Last-Write-Wins register.
///
/// [index] optionally pins the field to a stable wire index for
/// schema evolution. When omitted, index is assigned by declaration order.
class Lww {
  final int? index;

  const Lww({this.index});
}

/// Convenience constant for `@Lww()`.
const lww = Lww();

/// Marks an `int` field as a PN-Counter.
///
/// [index] optionally pins the field to a stable wire index.
class PnCounter {
  final int? index;

  const PnCounter({this.index});
}

/// Convenience constant for `@PnCounter()`.
const pnCounter = PnCounter();

/// Marks a `Set<T>` field as an OR-Set with add-wins semantics.
///
/// [index] optionally pins the field to a stable wire index.
class OrSet {
  final int? index;

  const OrSet({this.index});
}

/// Convenience constant for `@OrSet()`.
const orSet = OrSet();

/// Excludes a field from CRDT sync. The field exists only in the
/// local DTO and is not tracked, merged, or serialized.
class CrdtIgnore {
  const CrdtIgnore();
}

/// Convenience constant for `@CrdtIgnore()`.
const crdtIgnore = CrdtIgnore();
