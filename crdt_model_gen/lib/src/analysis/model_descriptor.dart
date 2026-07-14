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

  const FieldDescriptor({
    required this.name,
    required this.dartType,
    required this.kind,
    required this.index,
    required this.isNullable,
    this.elementType,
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

  /// CRDT-tracked fields (excludes id and ignored fields).
  final List<FieldDescriptor> fields;

  /// Fields annotated with `@CrdtIgnore`.
  final List<IgnoredFieldDescriptor> ignoredFields;

  const ModelDescriptor({
    required this.className,
    required this.idFieldName,
    required this.idFieldType,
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
