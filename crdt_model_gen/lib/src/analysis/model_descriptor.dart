/// The kind of CRDT strategy applied to a field.
enum CrdtFieldKind { lww, pnCounter, orSet }

/// Parsed metadata for a single CRDT-tracked field.
class FieldDescriptor {
  final String name;
  final String dartType;
  final CrdtFieldKind kind;
  final int index;
  final bool isNullable;

  /// For OrSet fields, the element type (e.g. `String` for `Set<String>`).
  final String? elementType;

  /// Source expression for a `ValueDecoder<T>` (see `field_codec.dart`) that
  /// decodes this field's CBOR payload back to its static type: [dartType]
  /// for `@lww` fields, [elementType] for `@orSet` fields. `null` for
  /// `@pnCounter` fields, which are always `int` and need no per-field
  /// decoder. Built by `type_decoder.dart` from the field's analyzer
  /// `DartType`, since the generator is the only place that still knows the
  /// static type once CBOR has erased it.
  final String? decoderExpr;

  /// Source expression for the value a missing `@lww` field decodes to when
  /// its payload predates the field: the constructor default, or `[]`/`{}`
  /// for a non-nullable collection. `null` means the decoder falls back to
  /// `null` (nullable) or throws (non-nullable scalar).
  final String? absentExpr;

  const FieldDescriptor({
    required this.name,
    required this.dartType,
    required this.kind,
    required this.index,
    required this.isNullable,
    this.elementType,
    this.decoderExpr,
    this.absentExpr,
  });

  @override
  String toString() => 'FieldDescriptor($name: $dartType, $kind, index=$index)';
}

/// Parsed metadata for a `@CrdtModel()` annotated class.
class ModelDescriptor {
  final String className;

  /// Name of the `@CrdtId` field.
  final String idFieldName;

  /// Dart type of the id field.
  final String idFieldType;

  /// Source expression for a `ValueDecoder<T>` that decodes the id field's
  /// CBOR payload back to [idFieldType]. See `FieldDescriptor.decoderExpr`.
  final String idDecoderExpr;

  /// CRDT-tracked fields (excludes id and ignored fields).
  final List<FieldDescriptor> fields;

  /// Fields annotated with `@CrdtIgnore`.
  final List<IgnoredFieldDescriptor> ignoredFields;

  const ModelDescriptor({
    required this.className,
    required this.idFieldName,
    required this.idFieldType,
    required this.idDecoderExpr,
    required this.fields,
    this.ignoredFields = const [],
  });

  /// Name of the generated wrapper class.
  String get wrapperClassName => '\$Crdt$className';

  /// Name of the generated mutator class.
  String get mutatorClassName => '_\$Crdt${className}Mutator';

  @override
  String toString() =>
      'ModelDescriptor($className, id=$idFieldName, fields=${fields.length})';
}

/// A field excluded from CRDT tracking.
class IgnoredFieldDescriptor {
  final String name;
  final String dartType;
  final bool isNullable;

  const IgnoredFieldDescriptor({
    required this.name,
    required this.dartType,
    required this.isNullable,
  });
}
