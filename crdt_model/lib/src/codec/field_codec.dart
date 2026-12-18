import 'dart:typed_data';

import 'package:cbor/cbor.dart';

import '../hlc/hlc_timestamp.dart';

/// Decodes a single CBOR value into a Dart value of type [T].
///
/// The generator builds one of these per field from the field's static Dart
/// type (see `crdt_model_gen`'s `type_decoder.dart`) and passes it to
/// [decodeLwwField]/[decodeOrSetField], because `T` alone can't rebuild a
/// generic collection once CBOR has erased it — see [decodeDartValue].
typedef ValueDecoder<T> = T Function(CborValue cbor);

/// Encodes an [HlcTimestamp] as a CBOR array `[logicalTimeUs, counter, nodeId]`.
CborValue encodeTimestamp(HlcTimestamp ts) => CborList([
  CborSmallInt(ts.logicalTimeUs),
  CborSmallInt(ts.counter),
  CborString(ts.nodeId),
]);

/// Decodes an [HlcTimestamp] from a CBOR list `[logicalTimeUs, counter, nodeId]`.
HlcTimestamp decodeTimestamp(CborValue cbor) {
  final list = (cbor as CborList).toList();
  return HlcTimestamp(
    (list[0] as CborInt).toInt(),
    (list[1] as CborInt).toInt(),
    (list[2] as CborString).toString(),
  );
}

/// Encodes a Dart value to CBOR.
CborValue encodeDartValue(Object? value) {
  if (value == null) return const CborNull();
  if (value is int) return CborSmallInt(value);
  if (value is double) return CborFloat(value);
  if (value is String) return CborString(value);
  if (value is bool) return CborBool(value);
  if (value is DateTime) return CborSmallInt(value.microsecondsSinceEpoch);
  if (value is Duration) return CborSmallInt(value.inMicroseconds);
  if (value is Uint8List) return CborBytes(value);
  if (value is List) return CborList(value.map(encodeDartValue).toList());
  if (value is Set) {
    return CborList(value.map((e) => encodeDartValue(e as Object?)).toList());
  }
  if (value is Map) {
    return CborMap({
      for (final entry in value.entries)
        encodeDartValue(entry.key as Object?): encodeDartValue(
          entry.value as Object?,
        ),
    });
  }
  throw ArgumentError('Cannot encode ${value.runtimeType} to CBOR');
}

// --- Primitive decoders -----------------------------------------------
//
// Each decodes one CBOR scalar kind. [decodeDartValue] uses these directly;
// the generator composes them (or wraps them via [decodeNullable],
// [decodeList], [decodeSet], [decodeMap]) into the per-field decoder it
// emits for collection and nullable types.

/// Decodes a CBOR integer to [int].
int decodeInt(CborValue cbor) => (cbor as CborInt).toInt();

/// Decodes a CBOR integer or float to [double].
double decodeDouble(CborValue cbor) =>
    cbor is CborInt ? cbor.toInt().toDouble() : (cbor as CborFloat).value;

/// Decodes a CBOR string to [String].
String decodeString(CborValue cbor) => (cbor as CborString).toString();

/// Decodes a CBOR boolean to [bool].
bool decodeBool(CborValue cbor) => (cbor as CborBool).value;

/// Decodes a [DateTime] encoded as CBOR microseconds-since-epoch.
DateTime decodeDateTimeValue(CborValue cbor) =>
    DateTime.fromMicrosecondsSinceEpoch((cbor as CborInt).toInt());

/// Decodes a [Duration] encoded as CBOR microseconds.
Duration decodeDurationValue(CborValue cbor) =>
    Duration(microseconds: (cbor as CborInt).toInt());

/// Decodes a CBOR byte string to [Uint8List].
Uint8List decodeBytesValue(CborValue cbor) =>
    Uint8List.fromList((cbor as CborBytes).bytes);

// --- Collection combinators ---------------------------------------------

/// Decodes a possibly-null value: CBOR null decodes to `null`, anything else
/// is handed to [decode].
T? decodeNullable<T>(CborValue cbor, ValueDecoder<T> decode) =>
    cbor is CborNull ? null : decode(cbor);

/// Decodes a CBOR array into a `List<E>`, decoding each element with
/// [decodeElement].
List<E> decodeList<E>(CborValue cbor, ValueDecoder<E> decodeElement) =>
    (cbor as CborList).map(decodeElement).toList();

/// Decodes a CBOR array into a `Set<E>`, decoding each element with
/// [decodeElement].
Set<E> decodeSet<E>(CborValue cbor, ValueDecoder<E> decodeElement) =>
    (cbor as CborList).map(decodeElement).toSet();

/// Decodes a CBOR map with string keys into a `Map<String, V>`, decoding
/// each value with [decodeValue].
Map<String, V> decodeMap<V>(CborValue cbor, ValueDecoder<V> decodeValue) => {
  for (final entry in (cbor as CborMap).entries)
    decodeString(entry.key): decodeValue(entry.value),
};

/// Decodes a CBOR value to the expected Dart type [T] from a runtime type
/// argument alone.
///
/// This only works for scalars — [int], [double], [String], [bool],
/// [DateTime], [Duration], [Uint8List] — and their nullable variants,
/// because `T` is erased at runtime: given `T = List<String>`, there is no
/// way to tell that the elements of the decoded `List<CborValue>` should
/// become [String]s rather than, say, `int`s. Decoding a generic collection
/// needs an explicit element decoder instead: use [decodeList], [decodeSet]
/// or [decodeMap], or call [decodeLwwField]/[decodeOrSetField] with a
/// `ValueDecoder`. The generator does this automatically for `@lww`/`@orSet`
/// fields typed as collections.
T decodeDartValue<T>(CborValue cbor) {
  if (cbor is CborNull) return null as T;
  if (cbor is CborInt) {
    if (T == int) return cbor.toInt() as T;
    if (T == double) return cbor.toInt().toDouble() as T;
    if (T == DateTime) return decodeDateTimeValue(cbor) as T;
    if (T == Duration) return decodeDurationValue(cbor) as T;
    return cbor.toInt() as T;
  }
  if (cbor is CborFloat) return cbor.value as T;
  if (cbor is CborString) return cbor.toString() as T;
  if (cbor is CborBool) return cbor.value as T;
  if (cbor is CborBytes) return decodeBytesValue(cbor) as T;
  if (cbor is CborList || cbor is CborMap) {
    throw ArgumentError(
      'decodeDartValue<$T> cannot rebuild a typed collection from a '
      'runtime type argument alone (it is erased by the time this runs). '
      'Use decodeList/decodeSet/decodeMap with an explicit element decoder, '
      'or pass a ValueDecoder to decodeLwwField/decodeOrSetField.',
    );
  }
  throw ArgumentError('Cannot decode ${cbor.runtimeType} to $T');
}
