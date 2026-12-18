/// Throws a [FormatException] naming the expected CBOR kind, what was being
/// decoded, and the runtime type actually found.
///
/// Internal to the package: not exported from `crdt_model.dart`.
Never unexpectedCbor(String expectedKind, String context, Object? cbor) =>
    throw FormatException(
      'Expected a CBOR $expectedKind for $context, got ${cbor.runtimeType}',
    );
