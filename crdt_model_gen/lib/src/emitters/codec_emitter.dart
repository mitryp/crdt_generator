import '../analysis/model_descriptor.dart';
import 'emit_helper.dart';

/// Emits `toCbor()` and `static fromCbor()` methods, plus a schema hash constant.
String emitCodec(ModelDescriptor model) {
  final h = EmitHelper(model);
  final buf = StringBuffer();

  // Informational only: fromCbor never compares it, so payloads from an
  // older schema are still accepted.
  final hashInput = model.fields
      .map((f) => '${f.index}:${f.dartType}:${f.kind.name}')
      .join(',');
  final schemaHash = _crc32(hashInput);
  buf.writeln('  static const _schemaHash = $schemaHash;');
  buf.writeln();

  _emitToCbor(buf, model, h);
  buf.writeln();
  _emitFromCbor(buf, model, h);

  return buf.toString();
}

void _emitToCbor(StringBuffer buf, ModelDescriptor model, EmitHelper h) {
  buf.writeln('  @override');
  buf.writeln('  Uint8List toCbor() => encodeRecord(');
  buf.writeln('    schemaHash: _schemaHash,');
  buf.writeln('    id: id,');
  buf.writeln('    fields: crdtFields,');
  buf.writeln('    deletedField: _deleted,');
  buf.writeln('    unknownFields: _unknownFields,');
  buf.writeln('  );');
}

void _emitFromCbor(StringBuffer buf, ModelDescriptor model, EmitHelper h) {
  buf.writeln('  static ${h.wrapperName} fromCbor(Uint8List bytes) {');
  buf.writeln('    final payload = decodePayload(bytes);');
  buf.writeln();

  // Collect unknown fields
  buf.writeln('    final knownIndices = <int>{');
  for (final field in model.fields) {
    buf.writeln('      ${field.index},');
  }
  buf.writeln('      -1, // deleted field');
  buf.writeln('    };');
  buf.writeln('    final unknownFields = <int, CborValue>{};');
  buf.writeln('    for (final entry in payload.fields.entries) {');
  buf.writeln('      if (!knownIndices.contains(entry.key)) {');
  buf.writeln('        unknownFields[entry.key] = entry.value;');
  buf.writeln('      }');
  buf.writeln('    }');
  buf.writeln();

  buf.writeln('    return ${h.wrapperName}._withUnknown(');
  buf.writeln('      id: (${model.idDecoderExpr})(payload.id),');

  for (final field in model.fields) {
    final idx = field.index;
    switch (field.kind) {
      case CrdtFieldKind.lww:
        buf.writeln(
          '      ${field.name}: decodeLwwField<${field.dartType}>(payload.fields[$idx], ${field.decoderExpr}, ${_absentArg(field.absentExpr)}context: \'${model.className}.${field.name}\'),',
        );
      case CrdtFieldKind.pnCounter:
        buf.writeln(
          '      ${field.name}: decodePnCounterField(payload.fields[$idx]),',
        );
      case CrdtFieldKind.orSet:
        buf.writeln(
          '      ${field.name}: decodeOrSetField<${field.elementType}>(payload.fields[$idx], ${field.decoderExpr}),',
        );
    }
  }

  buf.writeln(
    "      deleted: decodeLwwField<bool>(payload.fields[-1], decodeBool, absent: () => false, context: '${model.className}.deleted'),",
  );
  buf.writeln('      unknownFields: unknownFields,');
  buf.writeln('    );');
  buf.writeln('  }');
}

/// The `absent:` named argument for a missing LWW field, or empty if the
/// decoder's own fallback applies.
String _absentArg(String? absentExpr) =>
    absentExpr == null ? '' : 'absent: () => $absentExpr, ';

/// Simple CRC32 for schema hashing.
int _crc32(String input) {
  var crc = 0xFFFFFFFF;
  for (var i = 0; i < input.length; i++) {
    crc ^= input.codeUnitAt(i);
    for (var j = 0; j < 8; j++) {
      if (crc & 1 == 1) {
        crc = (crc >> 1) ^ 0xEDB88320;
      } else {
        crc >>= 1;
      }
    }
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}
