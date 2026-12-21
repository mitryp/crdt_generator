import 'dart:typed_data';

import 'package:cbor/cbor.dart';

import '../crdt/crdt_field.dart';
import '../hlc/hlc_timestamp.dart';
import 'cbor_errors.dart';
import 'field_codec.dart';

/// Wire format version.
const crdtWireVersion = 1;

/// Wire format keys.
const _keyVersion = 0;
const _keySchemaHash = 1;
const _keyId = 2;
const _keyFields = 3;

/// Per-field sub-keys.
const _fieldKeyValue = 0;
const _fieldKeyTimestamp = 1;
const _fieldKeyFlatTombstones = 2; // OrSet, old format: decode only
const _fieldKeyTombstones = 3; // OrSet: element -> tombstoned tokens

/// Encodes a CRDT record to CBOR bytes.
///
/// Wire layout:
/// ```
/// CBOR Map {
///   0: version (uint)
///   1: schemaHash (uint32)
///   2: id (any CBOR-encodable value)
///   3: fields (Map<uint, {0: value, 1: [logicalTimeUs, counter, nodeId], 2?: deleted}>)
/// }
/// ```
Uint8List encodeRecord({
  required int schemaHash,
  required Object id,
  required Map<int, CrdtField<Object?>> fields,
  required LwwField<bool> deletedField,
  Map<int, CborValue>? unknownFields,
}) {
  final fieldMap = <CborValue, CborValue>{};

  // Encode tracked fields
  for (final entry in fields.entries) {
    fieldMap[CborSmallInt(entry.key)] = _encodeField(entry.value);
  }

  // Encode deleted field at a reserved negative index
  fieldMap[CborSmallInt(-1)] = _encodeLwwField(deletedField);

  // Preserve unknown fields
  if (unknownFields != null) {
    for (final entry in unknownFields.entries) {
      fieldMap[CborSmallInt(entry.key)] = entry.value;
    }
  }

  final root = CborMap({
    CborSmallInt(_keyVersion): CborSmallInt(crdtWireVersion),
    CborSmallInt(_keySchemaHash): CborSmallInt(schemaHash),
    CborSmallInt(_keyId): encodeDartValue(id),
    CborSmallInt(_keyFields): CborMap(fieldMap),
  });

  return Uint8List.fromList(cbor.encode(root));
}

// CrdtField is sealed with exactly these three subtypes, so this switch is
// exhaustive without a fallback arm.
CborValue _encodeField(CrdtField<Object?> field) => switch (field) {
  LwwField<Object?> f => _encodeLwwField(f),
  PnCounterField f => _encodePnCounterField(f),
  OrSetField<Object?> f => _encodeOrSetField(f),
};

CborValue _encodeLwwField<T>(LwwField<T> field) => CborMap({
  CborSmallInt(_fieldKeyValue): encodeDartValue(field.value as Object?),
  CborSmallInt(_fieldKeyTimestamp): encodeTimestamp(field.updatedAt),
});

CborValue _encodePnCounterField(PnCounterField field) => CborMap({
  CborSmallInt(_fieldKeyValue): CborMap({
    CborString('+'): CborMap({
      for (final MapEntry(:key, :value) in field.increments.entries)
        CborString(key): CborSmallInt(value),
    }),
    CborString('-'): CborMap({
      for (final MapEntry(:key, :value) in field.decrements.entries)
        CborString(key): CborSmallInt(value),
    }),
  }),
  if (field.updatedAt != null)
    CborSmallInt(_fieldKeyTimestamp): encodeTimestamp(field.updatedAt!),
});

CborValue _encodeOrSetField<T>(OrSetField<T> field) => CborMap({
  CborSmallInt(_fieldKeyValue): CborMap({
    for (final MapEntry(:key, :value) in field.elements.entries)
      encodeDartValue(key as Object?): CborList(
        value.map(encodeTimestamp).toList(),
      ),
  }),
  CborSmallInt(_fieldKeyTombstones): CborMap({
    for (final MapEntry(:key, :value) in field.tombstones.entries)
      encodeDartValue(key as Object?): CborList(
        value.map(encodeTimestamp).toList(),
      ),
  }),
  if (field.updatedAt != null)
    CborSmallInt(_fieldKeyTimestamp): encodeTimestamp(field.updatedAt!),
});

/// Decoded raw payload before type-specific reconstruction.
class DecodedPayload {
  final int version;
  final int schemaHash;
  final CborValue id;
  final Map<int, CborValue> fields;

  DecodedPayload({
    required this.version,
    required this.schemaHash,
    required this.id,
    required this.fields,
  });
}

/// Decodes CBOR bytes into a raw payload for further processing.
DecodedPayload decodePayload(Uint8List bytes) {
  final root = switch (cbor.decode(bytes)) {
    CborMap m => m,
    final v => unexpectedCbor('map', 'the record payload', v),
  };

  final version = switch (root[CborSmallInt(_keyVersion)]) {
    null => 1,
    CborInt v => v.toInt(),
    final v => unexpectedCbor('int', 'the version field', v),
  };
  if (version != crdtWireVersion) {
    throw FormatException(
      'Unsupported wire version $version (expected $crdtWireVersion)',
    );
  }

  final schemaHash = switch (root[CborSmallInt(_keySchemaHash)]) {
    null => 0,
    CborInt v => v.toInt(),
    final v => unexpectedCbor('int', 'the schemaHash field', v),
  };

  final id =
      root[CborSmallInt(_keyId)] ??
      unexpectedCbor('value', 'the id field', null);

  final fieldsRaw = switch (root[CborSmallInt(_keyFields)]) {
    CborMap m => m,
    final v => unexpectedCbor('map', 'the fields entry', v),
  };
  final fields = <int, CborValue>{
    for (final MapEntry(:key, :value) in fieldsRaw.entries)
      switch (key) {
        CborInt k => k.toInt(),
        final v => unexpectedCbor('int', 'a field key', v),
      }: value,
  };

  return DecodedPayload(
    version: version,
    schemaHash: schemaHash,
    id: id,
    fields: fields,
  );
}

/// Decodes an LWW field from a CBOR map, or from its absence.
///
/// [decodeValue] decodes the stored value. The generator always builds one
/// from the field's static type, so that collection-typed fields
/// (`List<String>`, `Map<String, int>`, …) decode correctly.
///
/// [cbor] is `null` when the field's index is missing from the payload
/// (written before the field existed). The field then takes [absent]()
/// at [HlcTimestamp.zero], so any real write wins on merge. Without
/// [absent], a nullable `T` decodes to `null` and a non-nullable `T` throws
/// a [FormatException] naming [context].
LwwField<T> decodeLwwField<T>(
  CborValue? cbor,
  ValueDecoder<T> decodeValue, {
  T Function()? absent,
  String context = 'an LWW field',
}) {
  if (cbor == null) {
    final value = switch (absent) {
      final fallback? => fallback(),
      null when null is T => null as T,
      null => missingField(context),
    };
    return LwwField<T>(value, HlcTimestamp.zero);
  }
  final map = switch (cbor) {
    CborMap m => m,
    final v => unexpectedCbor('map', 'an LWW field', v),
  };
  final raw =
      map[CborSmallInt(_fieldKeyValue)] ??
      unexpectedCbor('value', 'an LWW field', null);
  final tsRaw =
      map[CborSmallInt(_fieldKeyTimestamp)] ??
      unexpectedCbor('timestamp', 'an LWW field', null);
  return LwwField(decodeValue(raw), decodeTimestamp(tsRaw));
}

/// Decodes a PnCounter field from a CBOR map, or from its absence.
///
/// [cborVal] is `null` when the field's index is missing from the payload
/// (written before this field existed), which decodes as an empty counter
/// (value `0`, no per-node increments/decrements) — the merge identity, so
/// it never outweighs a real write.
PnCounterField decodePnCounterField(CborValue? cborVal) {
  if (cborVal == null) return const PnCounterField();
  final map = switch (cborVal) {
    CborMap m => m,
    final v => unexpectedCbor('map', 'a PnCounter field', v),
  };
  final valueMap = switch (map[CborSmallInt(_fieldKeyValue)]) {
    CborMap m => m,
    final v => unexpectedCbor('map', 'a PnCounter field value', v),
  };
  final incMap = switch (valueMap[CborString('+')]) {
    CborMap m => m,
    final v => unexpectedCbor('map', 'PnCounter increments', v),
  };
  final decMap = switch (valueMap[CborString('-')]) {
    CborMap m => m,
    final v => unexpectedCbor('map', 'PnCounter decrements', v),
  };

  final increments = <String, int>{
    for (final MapEntry(:key, :value) in incMap.entries)
      decodeString(key): decodeInt(value),
  };
  final decrements = <String, int>{
    for (final MapEntry(:key, :value) in decMap.entries)
      decodeString(key): decodeInt(value),
  };

  // Absent on the old wire format, which didn't track this.
  final tsValue = map[CborSmallInt(_fieldKeyTimestamp)];
  final updatedAt = tsValue == null ? null : decodeTimestamp(tsValue);

  return PnCounterField(
    increments: increments,
    decrements: decrements,
    updatedAt: updatedAt,
  );
}

/// Decodes an OR-Set field from a CBOR map, or from its absence.
///
/// [decodeElement] decodes each set element. The generator always builds one
/// from the field's static element type, so that collection-typed elements
/// decode correctly.
///
/// [cborVal] is `null` when the field's index is missing from the payload
/// (written before this field existed), which decodes as an empty set with
/// no tombstones — the merge identity, so it never outweighs a real write.
///
/// Old payloads carry a flat tombstone list instead of per-element tombstones.
/// Each flat token is applied to every element that carries it, which keeps
/// the old meaning of that list.
OrSetField<T> decodeOrSetField<T>(
  CborValue? cborVal,
  ValueDecoder<T> decodeElement,
) {
  if (cborVal == null) return OrSetField<T>();
  final map = switch (cborVal) {
    CborMap m => m,
    final v => unexpectedCbor('map', 'an OR-set field', v),
  };
  final valueMap = switch (map[CborSmallInt(_fieldKeyValue)]) {
    CborMap m => m,
    final v => unexpectedCbor('map', 'an OR-set field value', v),
  };

  final elements = <T, Set<HlcTimestamp>>{
    for (final MapEntry(:key, :value) in valueMap.entries)
      decodeElement(key): switch (value) {
        CborList tokens => tokens.map(decodeTimestamp).toSet(),
        final v => unexpectedCbor('array', 'OR-set element timestamps', v),
      },
  };

  final tombstones = switch (map[CborSmallInt(_fieldKeyTombstones)]) {
    CborMap m => <T, Set<HlcTimestamp>>{
      for (final MapEntry(:key, :value) in m.entries)
        decodeElement(key): switch (value) {
          CborList tokens => tokens.map(decodeTimestamp).toSet(),
          final v => unexpectedCbor('array', 'OR-set element tombstones', v),
        },
    },
    null => switch (map[CborSmallInt(_fieldKeyFlatTombstones)]) {
      null => <T, Set<HlcTimestamp>>{},
      CborList v => _applyFlatTombstones(
        elements,
        v.map(decodeTimestamp).toSet(),
      ),
      final v => unexpectedCbor('array', 'OR-set tombstones', v),
    },
    final v => unexpectedCbor('map', 'OR-set tombstones', v),
  };

  // Absent on the old wire format, which didn't track this either.
  final tsValue = map[CborSmallInt(_fieldKeyTimestamp)];
  final updatedAt = tsValue == null ? null : decodeTimestamp(tsValue);

  return OrSetField(elements, tombstones, updatedAt);
}

/// Assigns each flat tombstone [flat] to the elements whose tokens contain it.
Map<T, Set<HlcTimestamp>> _applyFlatTombstones<T>(
  Map<T, Set<HlcTimestamp>> elements,
  Set<HlcTimestamp> flat,
) => {
  for (final e in elements.entries)
    if (e.value.intersection(flat).isNotEmpty)
      e.key: e.value.intersection(flat),
};
