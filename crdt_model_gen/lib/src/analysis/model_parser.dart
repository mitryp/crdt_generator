import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:source_gen/source_gen.dart';

import 'field_parser.dart';
import 'model_descriptor.dart';
import 'type_decoder.dart';
import 'validator.dart';

/// Parses a `@CrdtModel()` annotated class into a [ModelDescriptor].
ModelDescriptor parseModel(ClassElement classElement) {
  validateClass(classElement);

  final allFields =
      classElement.fields
          .where((f) => !f.isStatic && f.isOriginDeclaration)
          .toList();

  // Find the @CrdtId field
  final idFields = allFields.where(isIdField).toList();
  validateIdFields(idFields, classElement);
  final idField = idFields.first;
  validateIdFieldType(idField);

  final idDecoderExpr = buildDecoderExpr(idField.type);
  if (idDecoderExpr == null) {
    throw InvalidGenerationSourceError(
      '@CrdtId field "${idField.name!}" has unsupported type '
      '"${idField.type.getDisplayString()}". Supported types: '
      '$supportedTypesDescription.',
      element: idField,
    );
  }

  // Parse remaining fields
  final crdtFields = <FieldDescriptor>[];
  final ignoredFields = <IgnoredFieldDescriptor>[];
  var nextIndex = 0;

  for (final field in allFields) {
    if (isIdField(field)) continue;

    if (isIgnored(field)) {
      ignoredFields.add(
        IgnoredFieldDescriptor(
          name: field.name!,
          dartType: field.type.getDisplayString(),
          isNullable:
              field.type.nullabilitySuffix == NullabilitySuffix.question,
        ),
      );
      continue;
    }

    final descriptor = parseField(field, nextIndex, classElement);
    if (descriptor.index == nextIndex) {
      nextIndex++;
    }
    crdtFields.add(descriptor);
  }

  return ModelDescriptor(
    className: classElement.name!,
    idFieldName: idField.name!,
    idFieldType: idField.type.getDisplayString(),
    idDecoderExpr: idDecoderExpr,
    fields: crdtFields,
    ignoredFields: ignoredFields,
  );
}
