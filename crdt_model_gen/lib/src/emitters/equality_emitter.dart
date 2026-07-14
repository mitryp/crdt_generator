import '../analysis/model_descriptor.dart';
import 'emit_helper.dart';

/// Emits `==`, `hashCode`, and `toString()` for the wrapper class.
String emitEquality(ModelDescriptor model) {
  final h = EmitHelper(model);
  final buf = StringBuffer();

  // operator ==
  buf.writeln('  @override');
  buf.writeln('  bool operator ==(Object other) =>');
  buf.writeln('      identical(this, other) ||');
  buf.writeln('      other is ${h.wrapperName} &&');
  buf.writeln('          id == other.id &&');
  for (var i = 0; i < model.fields.length; i++) {
    final field = model.fields[i];
    final storage = h.fieldStorageName(field);
    final suffix = i == model.fields.length - 1 ? ' &&' : ' &&';
    buf.writeln('          $storage == other.$storage$suffix');
  }
  buf.writeln('          _deleted == other._deleted;');
  buf.writeln();

  // hashCode
  buf.writeln('  @override');
  buf.writeln('  int get hashCode => Object.hash(');
  buf.writeln('    id,');
  for (final field in model.fields) {
    buf.writeln('    ${h.fieldStorageName(field)},');
  }
  buf.writeln('    _deleted,');
  buf.writeln('  );');
  buf.writeln();

  // toString
  buf.writeln('  @override');
  buf.writeln('  String toString() {');
  final fieldStrs = model.fields
      .map((f) => '${f.name}: \$${f.name}')
      .join(', ');
  final escapedName = h.wrapperName.replaceAll('\$', '\\\$');
  buf.writeln(
    "    return '$escapedName(id: \$id, $fieldStrs, isDeleted: \$isDeleted)';",
  );
  buf.writeln('  }');

  return buf.toString();
}
