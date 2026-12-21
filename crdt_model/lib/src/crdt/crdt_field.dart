import 'package:collection/collection.dart';

import '../hlc/hlc_timestamp.dart';

/// Structural equality for field values: a `List`/`Set`/`Map` compares by
/// contents (recursively), not identity, so two replicas that decoded the
/// same value independently still compare equal. Falls back to plain `==`
/// for everything else. `Set` is always compared unordered (as it must be);
/// `List` order still matters.
const _valueEquality = DeepCollectionEquality();

HlcTimestamp? _laterOf(HlcTimestamp? a, HlcTimestamp? b) {
  if (a == null) return b;
  if (b == null) return a;
  return a > b ? a : b;
}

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
          _valueEquality.equals(value, other.value) &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(_valueEquality.hash(value), updatedAt);

  @override
  String toString() => 'LwwField($value @ $updatedAt)';
}

/// Positive-Negative Counter. Each node maintains independent increment
/// and decrement counters; the value is the sum of all increments minus
/// the sum of all decrements. Merge takes per-node max.
class PnCounterField extends CrdtField<int> {
  final Map<String, int> increments;
  final Map<String, int> decrements;

  /// Timestamp of the last increment/decrement, or `null` if never mutated.
  final HlcTimestamp? updatedAt;

  const PnCounterField({
    this.increments = const {},
    this.decrements = const {},
    this.updatedAt,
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

  PnCounterField increment(String nodeId, [int amount = 1, HlcTimestamp? ts]) {
    assert(amount > 0, 'Increment amount must be positive');
    final newIncrements = Map<String, int>.of(increments);
    newIncrements[nodeId] = (newIncrements[nodeId] ?? 0) + amount;
    return PnCounterField(
      increments: newIncrements,
      decrements: decrements,
      updatedAt: ts ?? updatedAt,
    );
  }

  PnCounterField decrement(String nodeId, [int amount = 1, HlcTimestamp? ts]) {
    assert(amount > 0, 'Decrement amount must be positive');
    final newDecrements = Map<String, int>.of(decrements);
    newDecrements[nodeId] = (newDecrements[nodeId] ?? 0) + amount;
    return PnCounterField(
      increments: increments,
      decrements: newDecrements,
      updatedAt: ts ?? updatedAt,
    );
  }

  PnCounterField merge(PnCounterField other) {
    final mergedInc = _mergeMax(increments, other.increments);
    final mergedDec = _mergeMax(decrements, other.decrements);
    return PnCounterField(
      increments: mergedInc,
      decrements: mergedDec,
      updatedAt: _laterOf(updatedAt, other.updatedAt),
    );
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
          _mapsEqual(decrements, other.decrements) &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(
      increments.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    Object.hashAllUnordered(
      decrements.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    updatedAt,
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
/// Adding an element creates a new token. Removing an element tombstones
/// only the tokens observed at removal time, so a concurrent add (a token
/// the remover never saw) survives a later merge.
///
/// Tokens are per element, not per mutation: one mutation can add several
/// elements under the same token, so tombstones are scoped to the element
/// they were observed on. Killing a token for one element never affects a
/// sibling that shares it.
///
/// Tombstoned tokens are kept forever rather than being pruned from
/// [elements]: that's what lets a merge with a replica that is still
/// unaware of the removal recognize the token and keep it dead. A real
/// deployment would eventually want to garbage-collect tombstones once
/// all replicas are known to have observed them (e.g. via a causal
/// stability check), but that is not implemented here.
class OrSetField<T> extends CrdtField<Set<T>> {
  /// Maps elements to every add-token ever observed for them, including
  /// ones that have since been tombstoned.
  final Map<T, Set<HlcTimestamp>> elements;

  /// Per element, the add-tokens removed for that element. An element is
  /// present iff it has at least one token not in its own entry here.
  final Map<T, Set<HlcTimestamp>> tombstones;

  /// Timestamp of the last add/remove, or `null` if never mutated.
  ///
  /// A tombstone is the *add*-token it kills, not the removal time, so this
  /// is tracked separately: otherwise a record whose only change is a
  /// removal would look untouched to "lastUpdatedAt > X" sync.
  final HlcTimestamp? updatedAt;

  const OrSetField([
    this.elements = const {},
    this.tombstones = const {},
    this.updatedAt,
  ]);

  @override
  Set<T> get value => {
    for (final entry in elements.entries)
      if (entry.value.any((t) => !_isTombstoned(entry.key, t))) entry.key,
  };

  /// Total number of tombstoned tokens across all elements.
  int get tombstoneCount =>
      tombstones.values.fold(0, (count, tokens) => count + tokens.length);

  bool _isTombstoned(T element, HlcTimestamp token) =>
      tombstones[element]?.contains(token) ?? false;

  OrSetField<T> add(T element, HlcTimestamp token) {
    final newElements = Map<T, Set<HlcTimestamp>>.of(elements);
    final tokens = Set<HlcTimestamp>.of(newElements[element] ?? {});
    tokens.add(token);
    newElements[element] = tokens;
    return OrSetField(newElements, tombstones, token);
  }

  /// Tombstones every add-token currently observed for [element], under
  /// [element] only. A concurrent add this replica hasn't seen yet is
  /// unaffected and will win once merged in.
  OrSetField<T> remove(T element, [HlcTimestamp? ts]) {
    final observed = elements[element];
    final newTombstones =
        (observed == null || observed.isEmpty)
            ? tombstones
            : {
              ...tombstones,
              element: {...?tombstones[element], ...observed},
            };
    return OrSetField(elements, newTombstones, ts ?? updatedAt);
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

    return OrSetField(
      merged,
      _unionPerElement(tombstones, other.tombstones),
      _laterOf(updatedAt, other.updatedAt),
    );
  }

  static Map<T, Set<HlcTimestamp>> _unionPerElement<T>(
    Map<T, Set<HlcTimestamp>> a,
    Map<T, Set<HlcTimestamp>> b,
  ) {
    final result = {
      for (final e in a.entries) e.key: {...e.value},
    };
    for (final e in b.entries) {
      result.update(
        e.key,
        (tokens) => tokens..addAll(e.value),
        ifAbsent: () => {...e.value},
      );
    }
    return result;
  }

  /// The latest add or remove timestamp observed by this field, or `null`
  /// if it has never been touched.
  ///
  /// Prefers the tracked [updatedAt]; falls back to scanning tokens for
  /// data decoded from the old wire format, which didn't carry it.
  HlcTimestamp? get lastChangedAt {
    var latest = updatedAt;
    for (final tokens in elements.values) {
      for (final t in tokens) {
        if (latest == null || t > latest) latest = t;
      }
    }
    for (final tokens in tombstones.values) {
      for (final t in tokens) {
        if (latest == null || t > latest) latest = t;
      }
    }
    return latest;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrSetField<T> &&
          _elementsEqual(elements, other.elements) &&
          _elementsEqual(tombstones, other.tombstones) &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(
    _tokenMapHash(elements),
    _tokenMapHash(tombstones),
    updatedAt,
  );

  static int _tokenMapHash<T>(Map<T, Set<HlcTimestamp>> m) =>
      Object.hashAllUnordered(
        m.entries.map(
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
