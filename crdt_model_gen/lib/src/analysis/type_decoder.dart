import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:source_gen/source_gen.dart';

final _dateTimeChecker = TypeChecker.fromUrl('dart:core#DateTime');
final _durationChecker = TypeChecker.fromUrl('dart:core#Duration');
final _uint8ListChecker = TypeChecker.fromUrl('dart:typed_data#Uint8List');

/// Builds a Dart source expression for a `ValueDecoder<T>` (see
/// `field_codec.dart`) that decodes CBOR into [type], or returns `null` if
/// [type] is not a supported LWW/OR-set value type.
///
/// The generator needs this because a runtime type parameter alone can't
/// rebuild a generic collection (`List<CborValue>` is not a `List<String>`
/// just because you ask for `T = List<String>`); only the generator, which
/// sees the field's static type at build time, can know what to decode each
/// element as.
///
/// Walks [type] recursively:
/// - a nullable type wraps its non-nullable decoder with `decodeNullable`;
/// - `int`, `double`, `String`, `bool`, `DateTime`, `Duration` and
///   `Uint8List` bottom out at a named primitive decoder;
/// - `List<E>` and `Set<E>` wrap their element decoder with `decodeList`/
///   `decodeSet`;
/// - `Map<String, V>` wraps its value decoder with `decodeMap` (only
///   `String` keys are supported, since the wire format doesn't carry
///   enough type information to decode arbitrary CBOR map keys back to `K`);
/// - anything else (custom classes, `Map` with non-`String` keys, etc.) is
///   unsupported and returns `null`, so the caller can raise a build-time
///   error with a source span instead of generating code that fails at
///   runtime.
String? buildDecoderExpr(DartType type) {
  final isNullable = type.nullabilitySuffix == NullabilitySuffix.question;
  final innerExpr = _buildNonNullDecoderExpr(type);
  if (innerExpr == null) return null;
  if (!isNullable) return innerExpr;
  return '(v) => decodeNullable(v, $innerExpr)';
}

String? _buildNonNullDecoderExpr(DartType type) {
  if (type.isDartCoreInt) return 'decodeInt';
  if (type.isDartCoreDouble) return 'decodeDouble';
  if (type.isDartCoreString) return 'decodeString';
  if (type.isDartCoreBool) return 'decodeBool';
  if (_dateTimeChecker.isExactlyType(type)) return 'decodeDateTimeValue';
  if (_durationChecker.isExactlyType(type)) return 'decodeDurationValue';
  if (_uint8ListChecker.isExactlyType(type)) return 'decodeBytesValue';

  if (type.isDartCoreList) {
    final elementExpr = buildDecoderExpr(
      (type as InterfaceType).typeArguments[0],
    );
    if (elementExpr == null) return null;
    return '(v) => decodeList(v, $elementExpr)';
  }

  if (type.isDartCoreSet) {
    final elementExpr = buildDecoderExpr(
      (type as InterfaceType).typeArguments[0],
    );
    if (elementExpr == null) return null;
    return '(v) => decodeSet(v, $elementExpr)';
  }

  if (type.isDartCoreMap) {
    final typeArgs = (type as InterfaceType).typeArguments;
    final keyType = typeArgs[0];
    if (!keyType.isDartCoreString ||
        keyType.nullabilitySuffix == NullabilitySuffix.question) {
      return null;
    }
    final valueExpr = buildDecoderExpr(typeArgs[1]);
    if (valueExpr == null) return null;
    return '(v) => decodeMap(v, $valueExpr)';
  }

  return null;
}

/// A human-readable description of the types [buildDecoderExpr] supports,
/// for error messages.
const supportedTypesDescription =
    'int, double, String, bool, DateTime, Duration, Uint8List, their '
    'nullable variants, and List<E>/Set<E>/Map<String, E> of supported '
    'types (nesting allowed)';

/// Whether [type] is a `List`, `Set` or `Map` (nullability doesn't matter:
/// `List<int>?` is still a list underneath).
///
/// Used to reject `@orSet` element types that are themselves collections:
/// OR-set membership is backed by a plain `Map<T, Set<HlcTimestamp>>`, which
/// relies on `T`'s own `==`/`hashCode` — identity-based for `List`/`Set`/
/// `Map` — so two elements that are "the same" by contents wouldn't be
/// recognized as the same set member.
bool isCollectionType(DartType type) =>
    type.isDartCoreList || type.isDartCoreSet || type.isDartCoreMap;
