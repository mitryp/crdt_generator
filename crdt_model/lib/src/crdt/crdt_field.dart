import '../hlc/hlc_timestamp.dart';

/// Base type for all CRDT fields.
sealed class CrdtField<T> {
  T get value;

  const CrdtField();
}

/// Last-Write-Wins register. Merge picks the entry with the highest HLC.
class LwwField<T> extends CrdtField<T> {
  @override
  final T value;
  final HlcTimestamp updatedAt;

  const LwwField(this.value, this.updatedAt);

  LwwField<T> withValue(T newValue, HlcTimestamp timestamp) =>
      LwwField(newValue, timestamp);

  LwwField<T> merge(LwwField<T> other) =>
      other.updatedAt > updatedAt ? other : this;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LwwField<T> &&
          value == other.value &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(value, updatedAt);

  @override
  String toString() => 'LwwField($value @ $updatedAt)';
}

/// Positive-Negative Counter. Each node maintains independent increment
/// and decrement counters; the value is the sum of all increments minus
/// the sum of all decrements. Merge takes per-node max.
class PnCounterField extends CrdtField<int> {
  final Map<String, int> increments;
  final Map<String, int> decrements;

  const PnCounterField({
    this.increments = const {},
    this.decrements = const {},
  });

  @override
  int get value {
    var sum = 0;
    for (final v in increments.values) {
      sum += v;
    }
    for (final v in decrements.values) {
      sum -= v;
    }
    return sum;
  }

  PnCounterField increment(String nodeId, [int amount = 1]) {
    assert(amount > 0, 'Increment amount must be positive');
    final newIncrements = Map<String, int>.of(increments);
    newIncrements[nodeId] = (newIncrements[nodeId] ?? 0) + amount;
    return PnCounterField(increments: newIncrements, decrements: decrements);
  }

  PnCounterField decrement(String nodeId, [int amount = 1]) {
    assert(amount > 0, 'Decrement amount must be positive');
    final newDecrements = Map<String, int>.of(decrements);
    newDecrements[nodeId] = (newDecrements[nodeId] ?? 0) + amount;
    return PnCounterField(increments: increments, decrements: newDecrements);
  }

  PnCounterField merge(PnCounterField other) {
    final mergedInc = _mergeMax(increments, other.increments);
    final mergedDec = _mergeMax(decrements, other.decrements);
    return PnCounterField(increments: mergedInc, decrements: mergedDec);
  }

  static Map<String, int> _mergeMax(Map<String, int> a, Map<String, int> b) {
    final result = Map<String, int>.of(a);
    for (final entry in b.entries) {
      final current = result[entry.key];
      if (current == null || entry.value > current) {
        result[entry.key] = entry.value;
      }
    }
    return result;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PnCounterField &&
          _mapsEqual(increments, other.increments) &&
          _mapsEqual(decrements, other.decrements);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(increments.entries.map((e) => Object.hash(e.key, e.value))),
    Object.hashAll(decrements.entries.map((e) => Object.hash(e.key, e.value))),
  );

  static bool _mapsEqual(Map<String, int> a, Map<String, int> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }

  @override
  String toString() =>
      'PnCounterField(value: $value, +$increments, -$decrements)';
}

/// Observed-Remove Set with add-wins semantics.
///
/// Each element is tagged with a set of add-tokens (HLC timestamps).
/// Adding an element creates a new token. Removing an element kills
/// only the tokens observed at removal time — concurrent adds survive.
class OrSetField<T> extends CrdtField<Set<T>> {
  /// Maps elements to their active add-tokens.
  final Map<T, Set<HlcTimestamp>> elements;

  const OrSetField([this.elements = const {}]);

  @override
  Set<T> get value => {
    for (final entry in elements.entries)
      if (entry.value.isNotEmpty) entry.key,
  };

  OrSetField<T> add(T element, HlcTimestamp token) {
    final newElements = Map<T, Set<HlcTimestamp>>.of(elements);
    final tokens = Set<HlcTimestamp>.of(newElements[element] ?? {});
    tokens.add(token);
    newElements[element] = tokens;
    return OrSetField(newElements);
  }

  OrSetField<T> remove(T element) {
    final newElements = Map<T, Set<HlcTimestamp>>.of(elements);
    newElements.remove(element);
    return OrSetField(newElements);
  }

  OrSetField<T> merge(OrSetField<T> other) {
    final allKeys = {...elements.keys, ...other.elements.keys};
    final merged = <T, Set<HlcTimestamp>>{};

    for (final key in allKeys) {
      final localTokens = elements[key] ?? {};
      final remoteTokens = other.elements[key] ?? {};
      final union = {...localTokens, ...remoteTokens};
      if (union.isNotEmpty) {
        merged[key] = union;
      }
    }

    return OrSetField(merged);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrSetField<T> && _elementsEqual(elements, other.elements);

  @override
  int get hashCode => Object.hashAll(
    elements.entries.map(
      (e) => Object.hash(e.key, Object.hashAllUnordered(e.value)),
    ),
  );

  static bool _elementsEqual<T>(
    Map<T, Set<HlcTimestamp>> a,
    Map<T, Set<HlcTimestamp>> b,
  ) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      final bSet = b[entry.key];
      if (bSet == null || bSet.length != entry.value.length) return false;
      if (!bSet.containsAll(entry.value)) return false;
    }
    return true;
  }

  @override
  String toString() => 'OrSetField($value)';
}
