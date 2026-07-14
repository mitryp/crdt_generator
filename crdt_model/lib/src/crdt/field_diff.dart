/// Describes a difference between two CRDT records for a single field.
class FieldDiff {
  final String fieldName;
  final Object? localValue;
  final Object? remoteValue;

  /// How the merge was resolved: `'local'`, `'remote'`, `'merged'`.
  final String resolution;

  const FieldDiff({
    required this.fieldName,
    required this.localValue,
    required this.remoteValue,
    required this.resolution,
  });

  @override
  String toString() =>
      'FieldDiff($fieldName: $localValue → $remoteValue [$resolution])';
}
