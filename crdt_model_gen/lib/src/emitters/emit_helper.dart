import '../analysis/model_descriptor.dart';

/// Utilities for emitting generated code.
class EmitHelper {
  final ModelDescriptor model;

  const EmitHelper(this.model);

  String get wrapperName => model.wrapperClassName;
  String get mutatorName => model.mutatorClassName;
  String get dtoName => model.className;

  /// Returns the CRDT field storage name for a field.
  String fieldStorageName(FieldDescriptor field) => '_${field.name}';

  /// Returns the type of the internal CRDT field storage.
  String fieldStorageType(FieldDescriptor field) => switch (field.kind) {
    CrdtFieldKind.lww => 'LwwField<${field.dartType}>',
    CrdtFieldKind.pnCounter => 'PnCounterField',
    CrdtFieldKind.orSet => 'OrSetField<${field.elementType}>',
  };

  /// Returns the user-facing getter return type.
  String fieldGetterType(FieldDescriptor field) => switch (field.kind) {
    CrdtFieldKind.lww => field.dartType,
    CrdtFieldKind.pnCounter => 'int',
    CrdtFieldKind.orSet => 'Set<${field.elementType}>',
  };
}
