import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';

import 'field_parser.dart';
import 'model_descriptor.dart';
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

    final descriptor = parseField(field, nextIndex);
    if (descriptor.index == nextIndex) {
      nextIndex++;
    }
    crdtFields.add(descriptor);
  }

  return ModelDescriptor(
    className: classElement.name!,
    idFieldName: idField.name!,
    idFieldType: idField.type.getDisplayString(),
    fields: crdtFields,
    ignoredFields: ignoredFields,
  );
}
