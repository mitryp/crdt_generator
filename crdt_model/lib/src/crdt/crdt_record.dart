import 'dart:typed_data';

import '../hlc/hlc_timestamp.dart';
import 'crdt_field.dart';

/// Interface implemented by all generated CRDT wrapper classes.
abstract class CrdtRecord {
  /// Unique identifier for this record.
  Object get id;

  /// Whether this record has been soft-deleted.
  bool get isDeleted;

  /// The LWW field tracking the deletion flag.
  LwwField<bool> get deletedField;

  /// Returns a map of field index to CRDT field for all tracked fields.
  Map<int, CrdtField<Object?>> get crdtFields;

  /// The highest HLC timestamp across all fields in this record.
  HlcTimestamp get lastUpdatedAt;

  /// Serializes this record to CBOR bytes.
  Uint8List toCbor();
}
