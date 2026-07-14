import 'dart:typed_data';

import 'package:cbor/cbor.dart';

import '../hlc/hlc_timestamp.dart';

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

/// Decodes a CBOR value to the expected Dart type [T].
T decodeDartValue<T>(CborValue cbor) {
  if (cbor is CborNull) return null as T;
  if (cbor is CborInt) {
    if (T == int) return cbor.toInt() as T;
    if (T == double) return cbor.toInt().toDouble() as T;
    // DateTime and Duration are encoded as int microseconds
    if (T == DateTime) {
      return DateTime.fromMicrosecondsSinceEpoch(cbor.toInt()) as T;
    }
    if (T == Duration) {
      return Duration(microseconds: cbor.toInt()) as T;
    }
    return cbor.toInt() as T;
  }
  if (cbor is CborFloat) return cbor.value as T;
  if (cbor is CborString) return cbor.toString() as T;
  if (cbor is CborBool) return cbor.value as T;
  if (cbor is CborBytes) return Uint8List.fromList(cbor.bytes) as T;
  if (cbor is CborList) return cbor.toList() as T;
  if (cbor is CborMap) return cbor.toObject() as T;
  throw ArgumentError('Cannot decode ${cbor.runtimeType} to $T');
}
