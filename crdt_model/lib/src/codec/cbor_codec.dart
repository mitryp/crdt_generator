import 'dart:typed_data';

import 'package:cbor/cbor.dart';

import '../crdt/crdt_field.dart';
import '../hlc/hlc_timestamp.dart';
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
const _fieldKeyTombstones = 2; // OrSet only; absent means no tombstones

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

CborValue _encodeField(CrdtField<Object?> field) {
  if (field is LwwField<Object?>) return _encodeLwwField(field);
  if (field is PnCounterField) return _encodePnCounterField(field);
  if (field is OrSetField<Object?>) return _encodeOrSetField(field);
  throw ArgumentError('Unknown field type: ${field.runtimeType}');
}

CborValue _encodeLwwField<T>(LwwField<T> field) => CborMap({
  CborSmallInt(_fieldKeyValue): encodeDartValue(field.value as Object?),
  CborSmallInt(_fieldKeyTimestamp): encodeTimestamp(field.updatedAt),
});

CborValue _encodePnCounterField(PnCounterField field) => CborMap({
  CborSmallInt(_fieldKeyValue): CborMap({
    CborString('+'): CborMap({
      for (final e in field.increments.entries)
        CborString(e.key): CborSmallInt(e.value),
    }),
    CborString('-'): CborMap({
      for (final e in field.decrements.entries)
        CborString(e.key): CborSmallInt(e.value),
    }),
  }),
  if (field.updatedAt != null)
    CborSmallInt(_fieldKeyTimestamp): encodeTimestamp(field.updatedAt!),
});

CborValue _encodeOrSetField<T>(OrSetField<T> field) => CborMap({
  CborSmallInt(_fieldKeyValue): CborMap({
    for (final e in field.elements.entries)
      encodeDartValue(e.key as Object?): CborList(
        e.value.map(encodeTimestamp).toList(),
      ),
  }),
  CborSmallInt(_fieldKeyTombstones): CborList(
    field.tombstones.map(encodeTimestamp).toList(),
  ),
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
  final root = cbor.decode(bytes) as CborMap;
  final map = root.toObject() as Map;

  final version = (map[0] as int?) ?? 1;
  if (version != crdtWireVersion) {
    throw FormatException(
      'Unsupported wire version $version (expected $crdtWireVersion)',
    );
  }

  final schemaHash = (map[1] as int?) ?? 0;
  final id = root[CborSmallInt(_keyId)]!;

  final fieldsRaw = root[CborSmallInt(_keyFields)]! as CborMap;
  final fields = <int, CborValue>{};
  for (final entry in fieldsRaw.entries) {
    fields[(entry.key as CborInt).toInt()] = entry.value;
  }

  return DecodedPayload(
    version: version,
    schemaHash: schemaHash,
    id: id,
    fields: fields,
  );
}

/// Decodes an LWW field from a CBOR map.
///
/// [decodeValue] decodes the stored value; if omitted, it falls back to
/// [decodeDartValue], which only supports scalar `T`s. The generator always
/// passes an explicit decoder, built from the field's static type, so that
/// collection-typed fields (`List<String>`, `Map<String, int>`, …) decode
/// correctly.
LwwField<T> decodeLwwField<T>(CborValue cbor, [ValueDecoder<T>? decodeValue]) {
  final map = cbor as CborMap;
  final raw = map[CborSmallInt(_fieldKeyValue)]!;
  final value =
      decodeValue != null ? decodeValue(raw) : decodeDartValue<T>(raw);
  final ts = decodeTimestamp(map[CborSmallInt(_fieldKeyTimestamp)]!);
  return LwwField(value, ts);
}

/// Decodes a PnCounter field from a CBOR map.
PnCounterField decodePnCounterField(CborValue cborVal) {
  final map = cborVal as CborMap;
  final valueMap = map[CborSmallInt(_fieldKeyValue)]! as CborMap;

  final incMap = valueMap[CborString('+')]! as CborMap;
  final decMap = valueMap[CborString('-')]! as CborMap;

  final increments = <String, int>{
    for (final e in incMap.entries)
      (e.key as CborString).toString(): (e.value as CborInt).toInt(),
  };
  final decrements = <String, int>{
    for (final e in decMap.entries)
      (e.key as CborString).toString(): (e.value as CborInt).toInt(),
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

/// Decodes an OR-Set field from a CBOR map.
///
/// [decodeElement] decodes each set element; if omitted, it falls back to
/// [decodeDartValue], which only supports scalar `T`s. The generator always
/// passes an explicit decoder, built from the field's static element type,
/// so that collection-typed elements decode correctly.
OrSetField<T> decodeOrSetField<T>(
  CborValue cborVal, [
  ValueDecoder<T>? decodeElement,
]) {
  final map = cborVal as CborMap;
  final valueMap = map[CborSmallInt(_fieldKeyValue)]! as CborMap;
  final decode = decodeElement ?? decodeDartValue<T>;

  final elements = <T, Set<HlcTimestamp>>{};
  for (final entry in valueMap.entries) {
    final key = decode(entry.key);
    final tokens =
        (entry.value as CborList).map((e) => decodeTimestamp(e)).toSet();
    elements[key] = tokens;
  }

  // Absent on the old wire format, which didn't track tombstones.
  final tombstonesRaw = map[CborSmallInt(_fieldKeyTombstones)];
  final tombstones =
      tombstonesRaw == null
          ? <HlcTimestamp>{}
          : (tombstonesRaw as CborList).map(decodeTimestamp).toSet();

  // Absent on the old wire format, which didn't track this either.
  final tsValue = map[CborSmallInt(_fieldKeyTimestamp)];
  final updatedAt = tsValue == null ? null : decodeTimestamp(tsValue);

  return OrSetField(elements, tombstones, updatedAt);
}
