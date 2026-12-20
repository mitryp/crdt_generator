/// Throws a [FormatException] naming the expected CBOR kind, what was being
/// decoded, and the runtime type actually found.
///
/// Internal to the package: not exported from `crdt_model.dart`.
Never unexpectedCbor(String expectedKind, String context, Object? cbor) =>
    throw FormatException(
      'Expected a CBOR $expectedKind for $context, got ${cbor.runtimeType}',
    );

/// Throws a [FormatException] for a non-nullable field with no declared
/// default that is missing from the payload (written before the field
/// existed).
///
/// Internal to the package: not exported from `crdt_model.dart`.
Never missingField(String context) =>
    throw FormatException(
      'Payload is missing required field "$context": it was written before '
      'this field existed and the field is non-nullable with no default.',
    );
