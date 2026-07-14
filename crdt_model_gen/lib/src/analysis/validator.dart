import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:source_gen/source_gen.dart';

/// Validates that the annotated element is a concrete, non-abstract class.
void validateClass(ClassElement classElement) {
  if (classElement.isAbstract) {
    throw InvalidGenerationSourceError(
      '@CrdtModel cannot be applied to abstract classes.',
      element: classElement,
    );
  }
}

/// Validates that exactly one `@CrdtId` field exists.
void validateIdFields(List<FieldElement> idFields, ClassElement classElement) {
  if (idFields.isEmpty) {
    throw InvalidGenerationSourceError(
      '@CrdtModel class "${classElement.name}" must have exactly one '
      '@CrdtId field.',
      element: classElement,
    );
  }
  if (idFields.length > 1) {
    throw InvalidGenerationSourceError(
      '@CrdtModel class "${classElement.name}" has ${idFields.length} '
      '@CrdtId fields, but exactly one is required.',
      element: idFields[1],
    );
  }
}

/// Validates that the `@CrdtId` field is non-nullable.
void validateIdFieldType(FieldElement idField) {
  if (idField.type.nullabilitySuffix == NullabilitySuffix.question) {
    throw InvalidGenerationSourceError(
      '@CrdtId field "${idField.name}" must not be nullable.',
      element: idField,
    );
  }
}
