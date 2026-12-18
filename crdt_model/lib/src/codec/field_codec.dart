import 'dart:typed_data';

import 'package:cbor/cbor.dart';

import '../hlc/hlc_timestamp.dart';

/// Decodes a single CBOR value into a Dart value of type [T].
///
/// The generator builds one of these per field from the field's static Dart
/// type (see `crdt_model_gen`'s `type_decoder.dart`) and passes it to
/// [decodeLwwField]/[decodeOrSetField], because `T` alone can't rebuild a
/// generic collection once CBOR has erased it.
typedef ValueDecoder<T> = T Function(CborValue cbor);

/// Throws a [FormatException] naming the expected CBOR kind, the Dart type
/// being decoded, and the actual runtime type found.
Never _unexpectedCbor(String expectedKind, String dartType, CborValue cbor) =>
    throw FormatException(
      'Expected a CBOR $expectedKind for $dartType, got ${cbor.runtimeType}',
    );

/// Encodes an [HlcTimestamp] as a CBOR array `[logicalTimeUs, counter, nodeId]`.
CborValue encodeTimestamp(HlcTimestamp ts) => switch (ts) {
  HlcTimestamp(:final logicalTimeUs, :final counter, :final nodeId) => CborList(
    [CborSmallInt(logicalTimeUs), CborSmallInt(counter), CborString(nodeId)],
  ),
};

/// Decodes an [HlcTimestamp] from a CBOR list `[logicalTimeUs, counter, nodeId]`.
HlcTimestamp decodeTimestamp(CborValue cbor) => switch (cbor) {
  [CborInt time, CborInt counter, CborString node] => HlcTimestamp(
    time.toInt(),
    counter.toInt(),
    node.toString(),
  ),
  _ => _unexpectedCbor(
    '3-element [int, int, string] list',
    'HlcTimestamp',
    cbor,
  ),
};

/// Encodes a Dart value to CBOR.
CborValue encodeDartValue(Object? value) => switch (value) {
  null => const CborNull(),
  int v => CborSmallInt(v),
  double v => CborFloat(v),
  String v => CborString(v),
  bool v => CborBool(v),
  DateTime v => CborSmallInt(v.microsecondsSinceEpoch),
  Duration v => CborSmallInt(v.inMicroseconds),
  // Must come before Iterable: Uint8List is a List<int>, and we want bytes
  // encoded as CborBytes, not a CborList of small ints.
  Uint8List v => CborBytes(v),
  Iterable v => CborList([for (final e in v) encodeDartValue(e)]),
  Map v => CborMap({
    for (final MapEntry(:key, :value) in v.entries)
      encodeDartValue(key): encodeDartValue(value),
  }),
  _ => throw ArgumentError('Cannot encode ${value.runtimeType} to CBOR'),
};

// --- Primitive decoders -----------------------------------------------
//
// Each decodes one CBOR scalar kind. The generator composes them (or wraps
// them via [decodeNullable], [decodeList], [decodeSet], [decodeMap]) into
// the per-field decoder it emits for every `@lww`/`@orSet` field.

/// Decodes a CBOR integer to [int].
int decodeInt(CborValue cbor) => switch (cbor) {
  CborInt v => v.toInt(),
  _ => _unexpectedCbor('int', 'int', cbor),
};

/// Decodes a CBOR integer or float to [double].
double decodeDouble(CborValue cbor) => switch (cbor) {
  CborFloat v => v.value,
  CborInt v => v.toInt().toDouble(),
  _ => _unexpectedCbor('float or int', 'double', cbor),
};

/// Decodes a CBOR string to [String].
String decodeString(CborValue cbor) => switch (cbor) {
  CborString v => v.toString(),
  _ => _unexpectedCbor('string', 'String', cbor),
};

/// Decodes a CBOR boolean to [bool].
bool decodeBool(CborValue cbor) => switch (cbor) {
  CborBool v => v.value,
  _ => _unexpectedCbor('bool', 'bool', cbor),
};

/// Decodes a [DateTime] encoded as CBOR microseconds-since-epoch.
DateTime decodeDateTimeValue(CborValue cbor) => switch (cbor) {
  CborInt v => DateTime.fromMicrosecondsSinceEpoch(v.toInt()),
  _ => _unexpectedCbor('int', 'DateTime', cbor),
};

/// Decodes a [Duration] encoded as CBOR microseconds.
Duration decodeDurationValue(CborValue cbor) => switch (cbor) {
  CborInt v => Duration(microseconds: v.toInt()),
  _ => _unexpectedCbor('int', 'Duration', cbor),
};

/// Decodes a CBOR byte string to [Uint8List].
Uint8List decodeBytesValue(CborValue cbor) => switch (cbor) {
  CborBytes v => Uint8List.fromList(v.bytes),
  _ => _unexpectedCbor('bytes', 'Uint8List', cbor),
};

// --- Collection combinators ---------------------------------------------

/// Decodes a possibly-null value: CBOR null decodes to `null`, anything else
/// is handed to [decode].
T? decodeNullable<T>(CborValue cbor, ValueDecoder<T> decode) => switch (cbor) {
  CborNull() => null,
  _ => decode(cbor),
};

/// Decodes a CBOR array into a `List<E>`, decoding each element with
/// [decodeElement].
List<E> decodeList<E>(CborValue cbor, ValueDecoder<E> decodeElement) =>
    switch (cbor) {
      CborList v => v.map(decodeElement).toList(),
      _ => _unexpectedCbor('array', 'List<$E>', cbor),
    };

/// Decodes a CBOR array into a `Set<E>`, decoding each element with
/// [decodeElement].
Set<E> decodeSet<E>(CborValue cbor, ValueDecoder<E> decodeElement) =>
    switch (cbor) {
      CborList v => v.map(decodeElement).toSet(),
      _ => _unexpectedCbor('array', 'Set<$E>', cbor),
    };

/// Decodes a CBOR map with string keys into a `Map<String, V>`, decoding
/// each value with [decodeValue].
Map<String, V> decodeMap<V>(CborValue cbor, ValueDecoder<V> decodeValue) =>
    switch (cbor) {
      CborMap v => {
        for (final MapEntry(:key, :value) in v.entries)
          decodeString(key): decodeValue(value),
      },
      _ => _unexpectedCbor('map', 'Map<String, $V>', cbor),
    };
