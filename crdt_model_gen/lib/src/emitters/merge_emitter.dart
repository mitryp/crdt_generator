import '../analysis/model_descriptor.dart';
import 'emit_helper.dart';

/// Emits the `merge()` method for the wrapper class.
String emitMerge(ModelDescriptor model) {
  final h = EmitHelper(model);
  final buf = StringBuffer();

  buf.writeln('  ${h.wrapperName} merge(${h.wrapperName} other) {');
  buf.writeln(
    '    assert(id == other.id, \'Cannot merge records with different IDs\');',
  );
  buf.writeln('    return ${h.wrapperName}._(');
  buf.writeln('      id: id,');

  for (final field in model.fields) {
    final storage = h.fieldStorageName(field);
    buf.writeln('      ${field.name}: $storage.merge(other.$storage),');
  }

  buf.writeln('      deleted: _deleted.merge(other._deleted),');
  buf.writeln('    );');
  buf.writeln('  }');

  return buf.toString();
}
