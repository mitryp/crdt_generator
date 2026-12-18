import '../analysis/model_descriptor.dart';
import 'emit_helper.dart';

/// Emits the `$CrdtX` wrapper class with field accessors.
String emitCrdtClass(ModelDescriptor model) {
  final h = EmitHelper(model);
  final buf = StringBuffer();

  buf.writeln('class ${h.wrapperName} implements CrdtRecord {');

  // Internal CRDT field storage
  for (final field in model.fields) {
    buf.writeln(
      '  final ${h.fieldStorageType(field)} ${h.fieldStorageName(field)};',
    );
  }
  buf.writeln('  final LwwField<bool> _deleted;');
  buf.writeln('  final Map<int, CborValue> _unknownFields;');
  buf.writeln();

  // ID field
  buf.writeln('  @override');
  buf.writeln('  final ${model.idFieldType} id;');
  buf.writeln();

  // Private constructor
  buf.writeln('  ${h.wrapperName}._({');
  buf.writeln('    required this.id,');
  for (final field in model.fields) {
    buf.writeln('    required ${h.fieldStorageType(field)} ${field.name},');
  }
  buf.writeln('    required LwwField<bool> deleted,');
  buf.writeln('  }) : ');
  final inits = <String>[];
  for (final field in model.fields) {
    inits.add('${h.fieldStorageName(field)} = ${field.name}');
  }
  inits.add('_deleted = deleted');
  inits.add('_unknownFields = const {}');
  buf.writeln('    ${inits.join(',\n    ')};');
  buf.writeln();

  // Constructor with unknown fields (for fromCbor)
  buf.writeln('  ${h.wrapperName}._withUnknown({');
  buf.writeln('    required this.id,');
  for (final field in model.fields) {
    buf.writeln('    required ${h.fieldStorageType(field)} ${field.name},');
  }
  buf.writeln('    required LwwField<bool> deleted,');
  buf.writeln('    required Map<int, CborValue> unknownFields,');
  buf.writeln('  }) : ');
  final inits2 = <String>[];
  for (final field in model.fields) {
    inits2.add('${h.fieldStorageName(field)} = ${field.name}');
  }
  inits2.add('_deleted = deleted');
  inits2.add('_unknownFields = unknownFields');
  buf.writeln('    ${inits2.join(',\n    ')};');
  buf.writeln();

  // Public getters for user-facing values
  for (final field in model.fields) {
    buf.writeln(
      '  ${h.fieldGetterType(field)} get ${field.name} => ${h.fieldStorageName(field)}.value;',
    );
  }
  buf.writeln();

  // CRDT field accessor getters
  for (final field in model.fields) {
    buf.writeln(
      '  ${h.fieldStorageType(field)} get ${field.name}Field => ${h.fieldStorageName(field)};',
    );
  }
  buf.writeln();

  // isDeleted
  buf.writeln('  @override');
  buf.writeln('  bool get isDeleted => _deleted.value;');
  buf.writeln();
  buf.writeln('  @override');
  buf.writeln('  LwwField<bool> get deletedField => _deleted;');
  buf.writeln();

  // dto getter
  _emitDtoGetter(buf, model, h);

  // crdtFields
  _emitCrdtFieldsGetter(buf, model, h);

  // lastUpdatedAt
  _emitLastUpdatedAt(buf, model, h);

  buf.writeln('}');

  return buf.toString();
}

void _emitDtoGetter(StringBuffer buf, ModelDescriptor model, EmitHelper h) {
  buf.writeln('  ${model.className} get dto => ${model.className}(');
  buf.writeln('    ${model.idFieldName}: id,');
  for (final field in model.fields) {
    buf.writeln('    ${field.name}: ${field.name},');
  }
  buf.writeln('  );');
  buf.writeln();
}

void _emitCrdtFieldsGetter(
  StringBuffer buf,
  ModelDescriptor model,
  EmitHelper h,
) {
  buf.writeln('  @override');
  buf.writeln('  Map<int, CrdtField<Object?>> get crdtFields => {');
  for (final field in model.fields) {
    buf.writeln('    ${field.index}: ${h.fieldStorageName(field)},');
  }
  buf.writeln('  };');
  buf.writeln();
}

void _emitLastUpdatedAt(StringBuffer buf, ModelDescriptor model, EmitHelper h) {
  buf.writeln('  @override');
  buf.writeln('  HlcTimestamp get lastUpdatedAt {');
  buf.writeln('    var latest = _deleted.updatedAt;');
  for (final field in model.fields) {
    final storage = h.fieldStorageName(field);
    switch (field.kind) {
      case CrdtFieldKind.lww:
        buf.writeln(
          '    if ($storage.updatedAt > latest) latest = $storage.updatedAt;',
        );
      case CrdtFieldKind.pnCounter:
        buf.writeln(
          '    if ($storage.updatedAt != null && $storage.updatedAt! > latest) { latest = $storage.updatedAt!; }',
        );
      case CrdtFieldKind.orSet:
        buf.writeln(
          '    if ($storage.lastChangedAt != null && $storage.lastChangedAt! > latest) { latest = $storage.lastChangedAt!; }',
        );
    }
  }
  buf.writeln('    return latest;');
  buf.writeln('  }');
  buf.writeln();
}
