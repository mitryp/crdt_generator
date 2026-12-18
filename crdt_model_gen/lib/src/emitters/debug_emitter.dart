import '../analysis/model_descriptor.dart';
import 'emit_helper.dart';

/// Emits `debugDump()` and `diff()` methods.
String emitDebug(ModelDescriptor model) {
  final h = EmitHelper(model);
  final buf = StringBuffer();

  _emitDebugDump(buf, model, h);
  buf.writeln();
  _emitDiff(buf, model, h);

  return buf.toString();
}

void _emitDebugDump(StringBuffer buf, ModelDescriptor model, EmitHelper h) {
  buf.writeln('  String debugDump() {');
  final escapedName = h.wrapperName.replaceAll('\$', '\\\$');
  buf.writeln("    final sb = StringBuffer('$escapedName {\\n');");
  buf.writeln("    sb.writeln('  id: \$id');");
  buf.writeln(
    "    sb.writeln('  isDeleted: \$isDeleted (\${_deleted.updatedAt})');",
  );
  for (final field in model.fields) {
    final storage = h.fieldStorageName(field);
    switch (field.kind) {
      case CrdtFieldKind.lww:
        buf.writeln(
          "    sb.writeln('  ${field.name}: \$${field.name} (\${$storage.updatedAt})');",
        );
      case CrdtFieldKind.pnCounter:
        buf.writeln(
          "    sb.writeln('  ${field.name}: \$${field.name} (inc: \${$storage.increments}, dec: \${$storage.decrements})');",
        );
      case CrdtFieldKind.orSet:
        buf.writeln(
          "    sb.writeln('  ${field.name}: \$${field.name} (\${$storage.tombstones.length} tombstoned)');",
        );
    }
  }
  buf.writeln("    sb.writeln('}');");
  buf.writeln('    return sb.toString();');
  buf.writeln('  }');
}

void _emitDiff(StringBuffer buf, ModelDescriptor model, EmitHelper h) {
  buf.writeln('  List<FieldDiff> diff(${h.wrapperName} other) {');
  buf.writeln('    final diffs = <FieldDiff>[];');

  for (final field in model.fields) {
    final storage = h.fieldStorageName(field);
    switch (field.kind) {
      case CrdtFieldKind.lww:
        buf.writeln('    if ($storage != other.$storage) {');
        buf.writeln('      final merged = $storage.merge(other.$storage);');
        buf.writeln('      diffs.add(FieldDiff(');
        buf.writeln("        fieldName: '${field.name}',");
        buf.writeln('        localValue: ${field.name},');
        buf.writeln('        remoteValue: other.${field.name},');
        buf.writeln(
          "        resolution: merged == $storage ? 'local' : 'remote',",
        );
        buf.writeln('      ));');
        buf.writeln('    }');
      case CrdtFieldKind.pnCounter:
        buf.writeln('    if ($storage != other.$storage) {');
        buf.writeln('      diffs.add(FieldDiff(');
        buf.writeln("        fieldName: '${field.name}',");
        buf.writeln('        localValue: ${field.name},');
        buf.writeln('        remoteValue: other.${field.name},');
        buf.writeln("        resolution: 'merged',");
        buf.writeln('      ));');
        buf.writeln('    }');
      case CrdtFieldKind.orSet:
        buf.writeln('    if ($storage != other.$storage) {');
        buf.writeln('      diffs.add(FieldDiff(');
        buf.writeln("        fieldName: '${field.name}',");
        buf.writeln('        localValue: ${field.name},');
        buf.writeln('        remoteValue: other.${field.name},');
        buf.writeln("        resolution: 'merged',");
        buf.writeln('      ));');
        buf.writeln('    }');
    }
  }

  buf.writeln('    if (_deleted != other._deleted) {');
  buf.writeln('      final merged = _deleted.merge(other._deleted);');
  buf.writeln('      diffs.add(FieldDiff(');
  buf.writeln("        fieldName: 'isDeleted',");
  buf.writeln('        localValue: isDeleted,');
  buf.writeln('        remoteValue: other.isDeleted,');
  buf.writeln("        resolution: merged == _deleted ? 'local' : 'remote',");
  buf.writeln('      ));');
  buf.writeln('    }');

  buf.writeln('    return diffs;');
  buf.writeln('  }');
}
