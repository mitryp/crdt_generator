import '../analysis/model_descriptor.dart';
import 'emit_helper.dart';

/// Emits the private `_$CrdtXMutator` proxy class and the
/// `CrdtContext` extension with typed `mutateX()` and `softDeleteX()`.
String emitMutator(ModelDescriptor model) {
  final h = EmitHelper(model);
  final buf = StringBuffer();

  _emitMutatorClass(buf, model, h);
  buf.writeln();
  _emitCreateFactory(buf, model, h);
  buf.writeln();
  _emitContextExtension(buf, model, h);

  return buf.toString();
}

void _emitMutatorClass(StringBuffer buf, ModelDescriptor model, EmitHelper h) {
  buf.writeln('class ${h.mutatorName} {');
  buf.writeln('  final HlcTimestamp _ts;');

  // Mutable state for each field
  for (final field in model.fields) {
    buf.writeln('  ${h.fieldStorageType(field)} ${h.fieldStorageName(field)};');
  }
  buf.writeln();

  // Constructor
  buf.writeln('  ${h.mutatorName}(this._ts, {');
  for (final field in model.fields) {
    buf.writeln('    required ${h.fieldStorageType(field)} ${field.name},');
  }
  buf.writeln('  }) : ');
  final inits =
      model.fields.map((f) => '${h.fieldStorageName(f)} = ${f.name}').toList();
  buf.writeln('    ${inits.join(',\n    ')};');
  buf.writeln();

  // Setters for LWW fields
  for (final field in model.fields) {
    switch (field.kind) {
      case CrdtFieldKind.lww:
        buf.writeln('  set ${field.name}(${field.dartType} value) {');
        buf.writeln(
          '    ${h.fieldStorageName(field)} = ${h.fieldStorageName(field)}.withValue(value, _ts);',
        );
        buf.writeln('  }');
        // Also expose getter for read access
        buf.writeln(
          '  ${field.dartType} get ${field.name} => ${h.fieldStorageName(field)}.value;',
        );
        buf.writeln();

      case CrdtFieldKind.pnCounter:
        // Expose += and -= via a proxy object or direct methods
        buf.writeln('  _PnCounterProxy get ${field.name} => _PnCounterProxy(');
        buf.writeln('    () => ${h.fieldStorageName(field)},');
        buf.writeln('    (v) => ${h.fieldStorageName(field)} = v,');
        buf.writeln('    _ts.nodeId,');
        buf.writeln('  );');
        buf.writeln();

      case CrdtFieldKind.orSet:
        buf.writeln(
          '  _OrSetProxy<${field.elementType}> get ${field.name} => _OrSetProxy(',
        );
        buf.writeln('    () => ${h.fieldStorageName(field)},');
        buf.writeln('    (v) => ${h.fieldStorageName(field)} = v,');
        buf.writeln('    _ts,');
        buf.writeln('  );');
        buf.writeln();
    }
  }

  buf.writeln('}');
}

void _emitCreateFactory(StringBuffer buf, ModelDescriptor model, EmitHelper h) {
  buf.writeln('extension ${h.wrapperName}Factory on ${h.wrapperName} {');
  buf.writeln('  static ${h.wrapperName} create(CrdtContext ctx, {');
  buf.writeln('    required ${model.idFieldType} id,');
  for (final field in model.fields) {
    switch (field.kind) {
      case CrdtFieldKind.lww:
        if (field.isNullable) {
          buf.writeln('    ${field.dartType} ${field.name},');
        } else {
          buf.writeln('    required ${field.dartType} ${field.name},');
        }
      case CrdtFieldKind.pnCounter:
        // Counter defaults to 0
        break;
      case CrdtFieldKind.orSet:
        // Set defaults to empty
        break;
    }
  }
  buf.writeln('  }) {');
  buf.writeln('    final ts = ctx.tick();');
  buf.writeln('    return ${h.wrapperName}._(');
  buf.writeln('      id: id,');
  for (final field in model.fields) {
    switch (field.kind) {
      case CrdtFieldKind.lww:
        buf.writeln('      ${field.name}: LwwField(${field.name}, ts),');
      case CrdtFieldKind.pnCounter:
        buf.writeln('      ${field.name}: const PnCounterField(),');
      case CrdtFieldKind.orSet:
        buf.writeln('      ${field.name}: const OrSetField(),');
    }
  }
  buf.writeln('      deleted: LwwField(false, ts),');
  buf.writeln('    );');
  buf.writeln('  }');
  buf.writeln('}');
}

void _emitContextExtension(
  StringBuffer buf,
  ModelDescriptor model,
  EmitHelper h,
) {
  final shortName = model.className;

  buf.writeln('extension ${h.wrapperName}Mutation on CrdtContext {');

  // mutateX method
  buf.writeln(
    '  ${h.wrapperName} mutate$shortName(${h.wrapperName} record, void Function(${h.mutatorName}) fn) {',
  );
  buf.writeln('    final ts = tick();');
  buf.writeln('    final mutator = ${h.mutatorName}(ts,');
  for (final field in model.fields) {
    buf.writeln('      ${field.name}: record.${h.fieldStorageName(field)},');
  }
  buf.writeln('    );');
  buf.writeln('    fn(mutator);');
  buf.writeln('    return ${h.wrapperName}._(');
  buf.writeln('      id: record.id,');
  for (final field in model.fields) {
    buf.writeln('      ${field.name}: mutator.${h.fieldStorageName(field)},');
  }
  buf.writeln('      deleted: record._deleted,');
  buf.writeln('    );');
  buf.writeln('  }');
  buf.writeln();

  // softDeleteX method
  buf.writeln(
    '  ${h.wrapperName} softDelete$shortName(${h.wrapperName} record) {',
  );
  buf.writeln('    final ts = tick();');
  buf.writeln('    return ${h.wrapperName}._(');
  buf.writeln('      id: record.id,');
  for (final field in model.fields) {
    buf.writeln('      ${field.name}: record.${h.fieldStorageName(field)},');
  }
  buf.writeln('      deleted: LwwField(true, ts),');
  buf.writeln('    );');
  buf.writeln('  }');

  buf.writeln('}');
}
