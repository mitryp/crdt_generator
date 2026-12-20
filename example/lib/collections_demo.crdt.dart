// dart format width=80
// ignore_for_file: library_private_types_in_public_api

part of 'collections_demo.dart';

// **************************************************************************
// CrdtModelGenerator
// **************************************************************************

class $CrdtCollectionsDemo implements CrdtRecord {
  final LwwField<List<String>> _tags;
  final LwwField<Map<String, int>> _counts;
  final LwwField<List<String>?> _maybeTags;
  final LwwField<List<List<int>>> _matrix;
  final LwwField<DateTime?> _reminderAt;
  final LwwField<Duration?> _snooze;
  final LwwField<bool> _deleted;
  final Map<int, CborValue> _unknownFields;

  @override
  final String id;

  $CrdtCollectionsDemo._({
    required this.id,
    required LwwField<List<String>> tags,
    required LwwField<Map<String, int>> counts,
    required LwwField<List<String>?> maybeTags,
    required LwwField<List<List<int>>> matrix,
    required LwwField<DateTime?> reminderAt,
    required LwwField<Duration?> snooze,
    required LwwField<bool> deleted,
  }) : _tags = tags,
       _counts = counts,
       _maybeTags = maybeTags,
       _matrix = matrix,
       _reminderAt = reminderAt,
       _snooze = snooze,
       _deleted = deleted,
       _unknownFields = const {};

  $CrdtCollectionsDemo._withUnknown({
    required this.id,
    required LwwField<List<String>> tags,
    required LwwField<Map<String, int>> counts,
    required LwwField<List<String>?> maybeTags,
    required LwwField<List<List<int>>> matrix,
    required LwwField<DateTime?> reminderAt,
    required LwwField<Duration?> snooze,
    required LwwField<bool> deleted,
    required Map<int, CborValue> unknownFields,
  }) : _tags = tags,
       _counts = counts,
       _maybeTags = maybeTags,
       _matrix = matrix,
       _reminderAt = reminderAt,
       _snooze = snooze,
       _deleted = deleted,
       _unknownFields = unknownFields;

  List<String> get tags => _tags.value;
  Map<String, int> get counts => _counts.value;
  List<String>? get maybeTags => _maybeTags.value;
  List<List<int>> get matrix => _matrix.value;
  DateTime? get reminderAt => _reminderAt.value;
  Duration? get snooze => _snooze.value;

  LwwField<List<String>> get tagsField => _tags;
  LwwField<Map<String, int>> get countsField => _counts;
  LwwField<List<String>?> get maybeTagsField => _maybeTags;
  LwwField<List<List<int>>> get matrixField => _matrix;
  LwwField<DateTime?> get reminderAtField => _reminderAt;
  LwwField<Duration?> get snoozeField => _snooze;

  @override
  bool get isDeleted => _deleted.value;

  @override
  LwwField<bool> get deletedField => _deleted;

  CollectionsDemo get dto => CollectionsDemo(
    id: id,
    tags: tags,
    counts: counts,
    maybeTags: maybeTags,
    matrix: matrix,
    reminderAt: reminderAt,
    snooze: snooze,
  );

  @override
  Map<int, CrdtField<Object?>> get crdtFields => {
    0: _tags,
    1: _counts,
    2: _maybeTags,
    3: _matrix,
    4: _reminderAt,
    5: _snooze,
  };

  @override
  HlcTimestamp get lastUpdatedAt {
    var latest = _deleted.updatedAt;
    if (_tags.updatedAt > latest) latest = _tags.updatedAt;
    if (_counts.updatedAt > latest) latest = _counts.updatedAt;
    if (_maybeTags.updatedAt > latest) latest = _maybeTags.updatedAt;
    if (_matrix.updatedAt > latest) latest = _matrix.updatedAt;
    if (_reminderAt.updatedAt > latest) latest = _reminderAt.updatedAt;
    if (_snooze.updatedAt > latest) latest = _snooze.updatedAt;
    return latest;
  }

  static const _schemaHash = 4098799002;

  @override
  Uint8List toCbor() => encodeRecord(
    schemaHash: _schemaHash,
    id: id,
    fields: crdtFields,
    deletedField: _deleted,
    unknownFields: _unknownFields,
  );

  static $CrdtCollectionsDemo fromCbor(Uint8List bytes) {
    final payload = decodePayload(bytes);

    final knownIndices = <int>{
      0,
      1,
      2,
      3,
      4,
      5,
      -1, // deleted field
    };
    final unknownFields = <int, CborValue>{};
    for (final entry in payload.fields.entries) {
      if (!knownIndices.contains(entry.key)) {
        unknownFields[entry.key] = entry.value;
      }
    }

    return $CrdtCollectionsDemo._withUnknown(
      id: (decodeString)(payload.id),
      tags: decodeLwwField<List<String>>(
        payload.fields[0],
        (v) => decodeList(v, decodeString),
        absent: () => [],
        context: 'CollectionsDemo.tags',
      ),
      counts: decodeLwwField<Map<String, int>>(
        payload.fields[1],
        (v) => decodeMap(v, decodeInt),
        absent: () => {},
        context: 'CollectionsDemo.counts',
      ),
      maybeTags: decodeLwwField<List<String>?>(
        payload.fields[2],
        (v) => decodeNullable(v, (v) => decodeList(v, decodeString)),
        context: 'CollectionsDemo.maybeTags',
      ),
      matrix: decodeLwwField<List<List<int>>>(
        payload.fields[3],
        (v) => decodeList(v, (v) => decodeList(v, decodeInt)),
        absent: () => [],
        context: 'CollectionsDemo.matrix',
      ),
      reminderAt: decodeLwwField<DateTime?>(
        payload.fields[4],
        (v) => decodeNullable(v, decodeDateTimeValue),
        context: 'CollectionsDemo.reminderAt',
      ),
      snooze: decodeLwwField<Duration?>(
        payload.fields[5],
        (v) => decodeNullable(v, decodeDurationValue),
        context: 'CollectionsDemo.snooze',
      ),
      deleted: decodeLwwField<bool>(
        payload.fields[-1],
        decodeBool,
        absent: () => false,
        context: 'CollectionsDemo.deleted',
      ),
      unknownFields: unknownFields,
    );
  }

  $CrdtCollectionsDemo merge($CrdtCollectionsDemo other) {
    assert(id == other.id, 'Cannot merge records with different IDs');
    return $CrdtCollectionsDemo._(
      id: id,
      tags: _tags.merge(other._tags),
      counts: _counts.merge(other._counts),
      maybeTags: _maybeTags.merge(other._maybeTags),
      matrix: _matrix.merge(other._matrix),
      reminderAt: _reminderAt.merge(other._reminderAt),
      snooze: _snooze.merge(other._snooze),
      deleted: _deleted.merge(other._deleted),
    );
  }

  String debugDump() {
    final sb = StringBuffer('\$CrdtCollectionsDemo {\n');
    sb.writeln('  id: $id');
    sb.writeln('  isDeleted: $isDeleted (${_deleted.updatedAt})');
    sb.writeln('  tags: $tags (${_tags.updatedAt})');
    sb.writeln('  counts: $counts (${_counts.updatedAt})');
    sb.writeln('  maybeTags: $maybeTags (${_maybeTags.updatedAt})');
    sb.writeln('  matrix: $matrix (${_matrix.updatedAt})');
    sb.writeln('  reminderAt: $reminderAt (${_reminderAt.updatedAt})');
    sb.writeln('  snooze: $snooze (${_snooze.updatedAt})');
    sb.writeln('}');
    return sb.toString();
  }

  List<FieldDiff> diff($CrdtCollectionsDemo other) {
    final diffs = <FieldDiff>[];
    if (_tags != other._tags) {
      final merged = _tags.merge(other._tags);
      diffs.add(
        FieldDiff(
          fieldName: 'tags',
          localValue: tags,
          remoteValue: other.tags,
          resolution: merged == _tags ? 'local' : 'remote',
        ),
      );
    }
    if (_counts != other._counts) {
      final merged = _counts.merge(other._counts);
      diffs.add(
        FieldDiff(
          fieldName: 'counts',
          localValue: counts,
          remoteValue: other.counts,
          resolution: merged == _counts ? 'local' : 'remote',
        ),
      );
    }
    if (_maybeTags != other._maybeTags) {
      final merged = _maybeTags.merge(other._maybeTags);
      diffs.add(
        FieldDiff(
          fieldName: 'maybeTags',
          localValue: maybeTags,
          remoteValue: other.maybeTags,
          resolution: merged == _maybeTags ? 'local' : 'remote',
        ),
      );
    }
    if (_matrix != other._matrix) {
      final merged = _matrix.merge(other._matrix);
      diffs.add(
        FieldDiff(
          fieldName: 'matrix',
          localValue: matrix,
          remoteValue: other.matrix,
          resolution: merged == _matrix ? 'local' : 'remote',
        ),
      );
    }
    if (_reminderAt != other._reminderAt) {
      final merged = _reminderAt.merge(other._reminderAt);
      diffs.add(
        FieldDiff(
          fieldName: 'reminderAt',
          localValue: reminderAt,
          remoteValue: other.reminderAt,
          resolution: merged == _reminderAt ? 'local' : 'remote',
        ),
      );
    }
    if (_snooze != other._snooze) {
      final merged = _snooze.merge(other._snooze);
      diffs.add(
        FieldDiff(
          fieldName: 'snooze',
          localValue: snooze,
          remoteValue: other.snooze,
          resolution: merged == _snooze ? 'local' : 'remote',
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
      other is $CrdtCollectionsDemo &&
          id == other.id &&
          _tags == other._tags &&
          _counts == other._counts &&
          _maybeTags == other._maybeTags &&
          _matrix == other._matrix &&
          _reminderAt == other._reminderAt &&
          _snooze == other._snooze &&
          _deleted == other._deleted;

  @override
  int get hashCode => Object.hash(
    id,
    _tags,
    _counts,
    _maybeTags,
    _matrix,
    _reminderAt,
    _snooze,
    _deleted,
  );

  @override
  String toString() {
    return '\$CrdtCollectionsDemo(id: $id, tags: $tags, counts: $counts, maybeTags: $maybeTags, matrix: $matrix, reminderAt: $reminderAt, snooze: $snooze, isDeleted: $isDeleted)';
  }
}

class _$CrdtCollectionsDemoMutator {
  final HlcTimestamp _ts;
  LwwField<List<String>> _tags;
  LwwField<Map<String, int>> _counts;
  LwwField<List<String>?> _maybeTags;
  LwwField<List<List<int>>> _matrix;
  LwwField<DateTime?> _reminderAt;
  LwwField<Duration?> _snooze;

  _$CrdtCollectionsDemoMutator(
    this._ts, {
    required LwwField<List<String>> tags,
    required LwwField<Map<String, int>> counts,
    required LwwField<List<String>?> maybeTags,
    required LwwField<List<List<int>>> matrix,
    required LwwField<DateTime?> reminderAt,
    required LwwField<Duration?> snooze,
  }) : _tags = tags,
       _counts = counts,
       _maybeTags = maybeTags,
       _matrix = matrix,
       _reminderAt = reminderAt,
       _snooze = snooze;

  set tags(List<String> value) {
    _tags = _tags.withValue(value, _ts);
  }

  List<String> get tags => _tags.value;

  set counts(Map<String, int> value) {
    _counts = _counts.withValue(value, _ts);
  }

  Map<String, int> get counts => _counts.value;

  set maybeTags(List<String>? value) {
    _maybeTags = _maybeTags.withValue(value, _ts);
  }

  List<String>? get maybeTags => _maybeTags.value;

  set matrix(List<List<int>> value) {
    _matrix = _matrix.withValue(value, _ts);
  }

  List<List<int>> get matrix => _matrix.value;

  set reminderAt(DateTime? value) {
    _reminderAt = _reminderAt.withValue(value, _ts);
  }

  DateTime? get reminderAt => _reminderAt.value;

  set snooze(Duration? value) {
    _snooze = _snooze.withValue(value, _ts);
  }

  Duration? get snooze => _snooze.value;
}

extension $CrdtCollectionsDemoFactory on $CrdtCollectionsDemo {
  static $CrdtCollectionsDemo create(
    CrdtContext ctx, {
    required String id,
    required List<String> tags,
    required Map<String, int> counts,
    List<String>? maybeTags,
    required List<List<int>> matrix,
    DateTime? reminderAt,
    Duration? snooze,
  }) {
    final ts = ctx.tick();
    return $CrdtCollectionsDemo._(
      id: id,
      tags: LwwField(tags, ts),
      counts: LwwField(counts, ts),
      maybeTags: LwwField(maybeTags, ts),
      matrix: LwwField(matrix, ts),
      reminderAt: LwwField(reminderAt, ts),
      snooze: LwwField(snooze, ts),
      deleted: LwwField(false, ts),
    );
  }
}

extension $CrdtCollectionsDemoMutation on CrdtContext {
  $CrdtCollectionsDemo mutateCollectionsDemo(
    $CrdtCollectionsDemo record,
    void Function(_$CrdtCollectionsDemoMutator) fn,
  ) {
    final ts = tick();
    final mutator = _$CrdtCollectionsDemoMutator(
      ts,
      tags: record._tags,
      counts: record._counts,
      maybeTags: record._maybeTags,
      matrix: record._matrix,
      reminderAt: record._reminderAt,
      snooze: record._snooze,
    );
    fn(mutator);
    return $CrdtCollectionsDemo._(
      id: record.id,
      tags: mutator._tags,
      counts: mutator._counts,
      maybeTags: mutator._maybeTags,
      matrix: mutator._matrix,
      reminderAt: mutator._reminderAt,
      snooze: mutator._snooze,
      deleted: record._deleted,
    );
  }

  $CrdtCollectionsDemo softDeleteCollectionsDemo($CrdtCollectionsDemo record) {
    final ts = tick();
    return $CrdtCollectionsDemo._(
      id: record.id,
      tags: record._tags,
      counts: record._counts,
      maybeTags: record._maybeTags,
      matrix: record._matrix,
      reminderAt: record._reminderAt,
      snooze: record._snooze,
      deleted: LwwField(true, ts),
    );
  }
}
