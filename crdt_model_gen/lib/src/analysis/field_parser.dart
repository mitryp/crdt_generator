import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:crdt_model/crdt_model.dart';
import 'package:source_gen/source_gen.dart';

import 'model_descriptor.dart';
import 'type_decoder.dart';

final _lwwChecker = TypeChecker.typeNamed(Lww);
final _pnCounterChecker = TypeChecker.typeNamed(PnCounter);
final _orSetChecker = TypeChecker.typeNamed(OrSet);
final _crdtIgnoreChecker = TypeChecker.typeNamed(CrdtIgnore);
final _crdtIdChecker = TypeChecker.typeNamed(CrdtId);

/// Whether a field is annotated with `@CrdtIgnore`.
bool isIgnored(FieldElement field) => _crdtIgnoreChecker.hasAnnotationOf(field);

/// Whether a field is annotated with `@CrdtId`.
bool isIdField(FieldElement field) => _crdtIdChecker.hasAnnotationOf(field);

/// Determines the CRDT kind and parses a field into a [FieldDescriptor].
///
/// [owner] is the class declaring [field], searched for a constructor default.
FieldDescriptor parseField(
  FieldElement field,
  int defaultIndex,
  ClassElement owner,
) {
  final type = field.type;
  final isNullable = type.nullabilitySuffix == NullabilitySuffix.question;
  final dartType = type.getDisplayString();

  if (_pnCounterChecker.hasAnnotationOf(field)) {
    _validatePnCounter(field, type);
    final index = _readIndex(_pnCounterChecker, field) ?? defaultIndex;
    return FieldDescriptor(
      name: field.name!,
      dartType: dartType,
      kind: CrdtFieldKind.pnCounter,
      index: index,
      isNullable: isNullable,
    );
  }

  if (_orSetChecker.hasAnnotationOf(field)) {
    _validateOrSet(field, type);
    final index = _readIndex(_orSetChecker, field) ?? defaultIndex;
    final elementDartType = (type as InterfaceType).typeArguments.first;
    final elementType = elementDartType.getDisplayString();
    if (isCollectionType(elementDartType)) {
      throw InvalidGenerationSourceError(
        '@orSet field "${field.name!}" has element type "$elementType", but '
        'OR-set elements must be scalar: Set/Map membership relies on the '
        "element's own ==/hashCode, and List/Set/Map compare by identity, "
        'not contents, so collection elements are not supported.',
        element: field,
      );
    }
    final decoderExpr = buildDecoderExpr(elementDartType);
    if (decoderExpr == null) {
      throw InvalidGenerationSourceError(
        '@orSet field "${field.name!}" has unsupported element type '
        '"$elementType". Supported element types: $supportedTypesDescription.',
        element: field,
      );
    }
    return FieldDescriptor(
      name: field.name!,
      dartType: dartType,
      kind: CrdtFieldKind.orSet,
      index: index,
      isNullable: isNullable,
      elementType: elementType,
      decoderExpr: decoderExpr,
    );
  }

  // Default or explicit @Lww
  final index =
      _lwwChecker.hasAnnotationOf(field)
          ? _readIndex(_lwwChecker, field) ?? defaultIndex
          : defaultIndex;

  final decoderExpr = buildDecoderExpr(type);
  if (decoderExpr == null) {
    throw InvalidGenerationSourceError(
      '@lww field "${field.name!}" has unsupported type "$dartType". '
      'Supported types: $supportedTypesDescription.',
      element: field,
    );
  }

  return FieldDescriptor(
    name: field.name!,
    dartType: dartType,
    kind: CrdtFieldKind.lww,
    index: index,
    isNullable: isNullable,
    decoderExpr: decoderExpr,
    absentExpr: _absentExpr(type, _constructorDefault(owner, field.name!)),
  );
}

/// The source of the default value that a constructor of [owner] declares for
/// the parameter [name], or `null` if none does.
String? _constructorDefault(ClassElement owner, String name) {
  for (final constructor in owner.constructors) {
    for (final param in constructor.formalParameters) {
      if (param.name == name && param.defaultValueCode != null) {
        return param.defaultValueCode;
      }
    }
  }
  return null;
}

/// The expression a missing `@lww` field takes when its payload predates
/// the field. See [FieldDescriptor.absentExpr].
String? _absentExpr(DartType type, String? defaultCode) {
  if (defaultCode != null) return defaultCode;
  if (type.nullabilitySuffix == NullabilitySuffix.question) return null;
  if (type.isDartCoreList) return '[]';
  if (type.isDartCoreSet || type.isDartCoreMap) return '{}';
  return null;
}

int? _readIndex(TypeChecker checker, FieldElement field) {
  final annotation = checker.firstAnnotationOf(field);
  if (annotation == null) return null;
  return annotation.getField('index')?.toIntValue();
}

void _validatePnCounter(FieldElement field, DartType type) {
  if (!type.isDartCoreInt) {
    throw InvalidGenerationSourceError(
      '@PnCounter can only be applied to int fields, '
      'but "${field.name!}" is ${type.getDisplayString()}.',
      element: field,
    );
  }
}

void _validateOrSet(FieldElement field, DartType type) {
  if (type is! InterfaceType ||
      !TypeChecker.fromUrl('dart:core#Set').isExactlyType(type)) {
    throw InvalidGenerationSourceError(
      '@OrSet can only be applied to Set<T> fields, '
      'but "${field.name!}" is ${type.getDisplayString()}.',
      element: field,
    );
  }
}
