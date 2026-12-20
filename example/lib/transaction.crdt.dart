// dart format width=80
// ignore_for_file: library_private_types_in_public_api

part of 'transaction.dart';

// **************************************************************************
// CrdtModelGenerator
// **************************************************************************

class $CrdtTransaction implements CrdtRecord {
  final LwwField<double> _amount;
  final LwwField<String> _category;
  final PnCounterField _splitCount;
  final OrSetField<String> _tags;
  final LwwField<bool> _deleted;
  final Map<int, CborValue> _unknownFields;

  @override
  final String id;

  $CrdtTransaction._({
    required this.id,
    required LwwField<double> amount,
    required LwwField<String> category,
    required PnCounterField splitCount,
    required OrSetField<String> tags,
    required LwwField<bool> deleted,
  }) : _amount = amount,
       _category = category,
       _splitCount = splitCount,
       _tags = tags,
       _deleted = deleted,
       _unknownFields = const {};

  $CrdtTransaction._withUnknown({
    required this.id,
    required LwwField<double> amount,
    required LwwField<String> category,
    required PnCounterField splitCount,
    required OrSetField<String> tags,
    required LwwField<bool> deleted,
    required Map<int, CborValue> unknownFields,
  }) : _amount = amount,
       _category = category,
       _splitCount = splitCount,
       _tags = tags,
       _deleted = deleted,
       _unknownFields = unknownFields;

  double get amount => _amount.value;
  String get category => _category.value;
  int get splitCount => _splitCount.value;
  Set<String> get tags => _tags.value;

  LwwField<double> get amountField => _amount;
  LwwField<String> get categoryField => _category;
  PnCounterField get splitCountField => _splitCount;
  OrSetField<String> get tagsField => _tags;

  @override
  bool get isDeleted => _deleted.value;

  @override
  LwwField<bool> get deletedField => _deleted;

  Transaction get dto => Transaction(
    id: id,
    amount: amount,
    category: category,
    splitCount: splitCount,
    tags: tags,
  );

  @override
  Map<int, CrdtField<Object?>> get crdtFields => {
    0: _amount,
    1: _category,
    2: _splitCount,
    3: _tags,
  };

  @override
  HlcTimestamp get lastUpdatedAt {
    var latest = _deleted.updatedAt;
    if (_amount.updatedAt > latest) latest = _amount.updatedAt;
    if (_category.updatedAt > latest) latest = _category.updatedAt;
    if (_splitCount.updatedAt != null && _splitCount.updatedAt! > latest) {
      latest = _splitCount.updatedAt!;
    }
    if (_tags.lastChangedAt != null && _tags.lastChangedAt! > latest) {
      latest = _tags.lastChangedAt!;
    }
    return latest;
  }

  static const _schemaHash = 1145947745;

  @override
  Uint8List toCbor() => encodeRecord(
    schemaHash: _schemaHash,
    id: id,
    fields: crdtFields,
    deletedField: _deleted,
    unknownFields: _unknownFields,
  );

  static $CrdtTransaction fromCbor(Uint8List bytes) {
    final payload = decodePayload(bytes);

    final knownIndices = <int>{
      0,
      1,
      2,
      3,
      -1, // deleted field
    };
    final unknownFields = <int, CborValue>{};
    for (final entry in payload.fields.entries) {
      if (!knownIndices.contains(entry.key)) {
        unknownFields[entry.key] = entry.value;
      }
    }

    return $CrdtTransaction._withUnknown(
      id: (decodeString)(payload.id),
      amount: decodeLwwField<double>(
        payload.fields[0],
        decodeDouble,
        context: 'Transaction.amount',
      ),
      category: decodeLwwField<String>(
        payload.fields[1],
        decodeString,
        context: 'Transaction.category',
      ),
      splitCount: decodePnCounterField(payload.fields[2]),
      tags: decodeOrSetField<String>(payload.fields[3], decodeString),
      deleted: decodeLwwField<bool>(
        payload.fields[-1],
        decodeBool,
        absent: () => false,
        context: 'Transaction.deleted',
      ),
      unknownFields: unknownFields,
    );
  }

  $CrdtTransaction merge($CrdtTransaction other) {
    assert(id == other.id, 'Cannot merge records with different IDs');
    return $CrdtTransaction._(
      id: id,
      amount: _amount.merge(other._amount),
      category: _category.merge(other._category),
      splitCount: _splitCount.merge(other._splitCount),
      tags: _tags.merge(other._tags),
      deleted: _deleted.merge(other._deleted),
    );
  }

  String debugDump() {
    final sb = StringBuffer('\$CrdtTransaction {\n');
    sb.writeln('  id: $id');
    sb.writeln('  isDeleted: $isDeleted (${_deleted.updatedAt})');
    sb.writeln('  amount: $amount (${_amount.updatedAt})');
    sb.writeln('  category: $category (${_category.updatedAt})');
    sb.writeln(
      '  splitCount: $splitCount (inc: ${_splitCount.increments}, dec: ${_splitCount.decrements})',
    );
    sb.writeln('  tags: $tags (${_tags.tombstones.length} tombstoned)');
    sb.writeln('}');
    return sb.toString();
  }

  List<FieldDiff> diff($CrdtTransaction other) {
    final diffs = <FieldDiff>[];
    if (_amount != other._amount) {
      final merged = _amount.merge(other._amount);
      diffs.add(
        FieldDiff(
          fieldName: 'amount',
          localValue: amount,
          remoteValue: other.amount,
          resolution: merged == _amount ? 'local' : 'remote',
        ),
      );
    }
    if (_category != other._category) {
      final merged = _category.merge(other._category);
      diffs.add(
        FieldDiff(
          fieldName: 'category',
          localValue: category,
          remoteValue: other.category,
          resolution: merged == _category ? 'local' : 'remote',
        ),
      );
    }
    if (_splitCount != other._splitCount) {
      diffs.add(
        FieldDiff(
          fieldName: 'splitCount',
          localValue: splitCount,
          remoteValue: other.splitCount,
          resolution: 'merged',
        ),
      );
    }
    if (_tags != other._tags) {
      diffs.add(
        FieldDiff(
          fieldName: 'tags',
          localValue: tags,
          remoteValue: other.tags,
          resolution: 'merged',
        ),
      );
    }
    if (_deleted != other._deleted) {
      final merged = _deleted.merge(other._deleted);
      diffs.add(
        FieldDiff(
          fieldName: 'isDeleted',
          localValue: isDeleted,
          remoteValue: other.isDeleted,
          resolution: merged == _deleted ? 'local' : 'remote',
        ),
      );
    }
    return diffs;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is $CrdtTransaction &&
          id == other.id &&
          _amount == other._amount &&
          _category == other._category &&
          _splitCount == other._splitCount &&
          _tags == other._tags &&
          _deleted == other._deleted;

  @override
  int get hashCode =>
      Object.hash(id, _amount, _category, _splitCount, _tags, _deleted);

  @override
  String toString() {
    return '\$CrdtTransaction(id: $id, amount: $amount, category: $category, splitCount: $splitCount, tags: $tags, isDeleted: $isDeleted)';
  }
}

class _$CrdtTransactionMutator {
  final HlcTimestamp _ts;
  LwwField<double> _amount;
  LwwField<String> _category;
  PnCounterField _splitCount;
  OrSetField<String> _tags;

  _$CrdtTransactionMutator(
    this._ts, {
    required LwwField<double> amount,
    required LwwField<String> category,
    required PnCounterField splitCount,
    required OrSetField<String> tags,
  }) : _amount = amount,
       _category = category,
       _splitCount = splitCount,
       _tags = tags;

  set amount(double value) {
    _amount = _amount.withValue(value, _ts);
  }

  double get amount => _amount.value;

  set category(String value) {
    _category = _category.withValue(value, _ts);
  }

  String get category => _category.value;

  _PnCounterProxy get splitCount =>
      _PnCounterProxy(() => _splitCount, (v) => _splitCount = v, _ts);

  _OrSetProxy<String> get tags =>
      _OrSetProxy(() => _tags, (v) => _tags = v, _ts);
}

extension $CrdtTransactionFactory on $CrdtTransaction {
  static $CrdtTransaction create(
    CrdtContext ctx, {
    required String id,
    required double amount,
    required String category,
  }) {
    final ts = ctx.tick();
    return $CrdtTransaction._(
      id: id,
      amount: LwwField(amount, ts),
      category: LwwField(category, ts),
      splitCount: const PnCounterField(),
      tags: const OrSetField(),
      deleted: LwwField(false, ts),
    );
  }
}

extension $CrdtTransactionMutation on CrdtContext {
  $CrdtTransaction mutateTransaction(
    $CrdtTransaction record,
    void Function(_$CrdtTransactionMutator) fn,
  ) {
    final ts = tick();
    final mutator = _$CrdtTransactionMutator(
      ts,
      amount: record._amount,
      category: record._category,
      splitCount: record._splitCount,
      tags: record._tags,
    );
    fn(mutator);
    return $CrdtTransaction._(
      id: record.id,
      amount: mutator._amount,
      category: mutator._category,
      splitCount: mutator._splitCount,
      tags: mutator._tags,
      deleted: record._deleted,
    );
  }

  $CrdtTransaction softDeleteTransaction($CrdtTransaction record) {
    final ts = tick();
    return $CrdtTransaction._(
      id: record.id,
      amount: record._amount,
      category: record._category,
      splitCount: record._splitCount,
      tags: record._tags,
      deleted: LwwField(true, ts),
    );
  }
}

class _PnCounterProxy {
  final PnCounterField Function() _get;
  final void Function(PnCounterField) _set;
  final HlcTimestamp _ts;

  _PnCounterProxy(this._get, this._set, this._ts);

  int get value => _get().value;

  void operator +(int amount) {
    _set(_get().increment(_ts.nodeId, amount, _ts));
  }

  void operator -(int amount) {
    _set(_get().decrement(_ts.nodeId, amount, _ts));
  }

  void increment([int amount = 1]) {
    _set(_get().increment(_ts.nodeId, amount, _ts));
  }

  void decrement([int amount = 1]) {
    _set(_get().decrement(_ts.nodeId, amount, _ts));
  }
}

class _OrSetProxy<T> {
  final OrSetField<T> Function() _get;
  final void Function(OrSetField<T>) _set;
  final HlcTimestamp _ts;

  _OrSetProxy(this._get, this._set, this._ts);

  Set<T> get value => _get().value;

  void add(T element) {
    _set(_get().add(element, _ts));
  }

  void remove(T element) {
    _set(_get().remove(element, _ts));
  }

  void addAll(Iterable<T> elements) {
    var field = _get();
    for (final e in elements) {
      field = field.add(e, _ts);
    }
    _set(field);
  }
}
