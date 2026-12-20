// dart format width=80
// ignore_for_file: library_private_types_in_public_api

part of 'position_like.dart';

// **************************************************************************
// CrdtModelGenerator
// **************************************************************************

class $CrdtPositionLike implements CrdtRecord {
  final LwwField<String> _name;
  final PnCounterField _assignments;
  final OrSetField<String> _tags;
  final LwwField<String?> _icon;
  final LwwField<String> _colour;
  final LwwField<List<String>> _notes;
  final LwwField<bool> _deleted;
  final Map<int, CborValue> _unknownFields;

  @override
  final String id;

  $CrdtPositionLike._({
    required this.id,
    required LwwField<String> name,
    required PnCounterField assignments,
    required OrSetField<String> tags,
    required LwwField<String?> icon,
    required LwwField<String> colour,
    required LwwField<List<String>> notes,
    required LwwField<bool> deleted,
  }) : _name = name,
       _assignments = assignments,
       _tags = tags,
       _icon = icon,
       _colour = colour,
       _notes = notes,
       _deleted = deleted,
       _unknownFields = const {};

  $CrdtPositionLike._withUnknown({
    required this.id,
    required LwwField<String> name,
    required PnCounterField assignments,
    required OrSetField<String> tags,
    required LwwField<String?> icon,
    required LwwField<String> colour,
    required LwwField<List<String>> notes,
    required LwwField<bool> deleted,
    required Map<int, CborValue> unknownFields,
  }) : _name = name,
       _assignments = assignments,
       _tags = tags,
       _icon = icon,
       _colour = colour,
       _notes = notes,
       _deleted = deleted,
       _unknownFields = unknownFields;

  String get name => _name.value;
  int get assignments => _assignments.value;
  Set<String> get tags => _tags.value;
  String? get icon => _icon.value;
  String get colour => _colour.value;
  List<String> get notes => _notes.value;

  LwwField<String> get nameField => _name;
  PnCounterField get assignmentsField => _assignments;
  OrSetField<String> get tagsField => _tags;
  LwwField<String?> get iconField => _icon;
  LwwField<String> get colourField => _colour;
  LwwField<List<String>> get notesField => _notes;

  @override
  bool get isDeleted => _deleted.value;

  @override
  LwwField<bool> get deletedField => _deleted;

  PositionLike get dto => PositionLike(
    id: id,
    name: name,
    assignments: assignments,
    tags: tags,
    icon: icon,
    colour: colour,
    notes: notes,
  );

  @override
  Map<int, CrdtField<Object?>> get crdtFields => {
    0: _name,
    1: _assignments,
    2: _tags,
    3: _icon,
    4: _colour,
    5: _notes,
  };

  @override
  HlcTimestamp get lastUpdatedAt {
    var latest = _deleted.updatedAt;
    if (_name.updatedAt > latest) latest = _name.updatedAt;
    if (_assignments.updatedAt != null && _assignments.updatedAt! > latest) {
      latest = _assignments.updatedAt!;
    }
    if (_tags.lastChangedAt != null && _tags.lastChangedAt! > latest) {
      latest = _tags.lastChangedAt!;
    }
    if (_icon.updatedAt > latest) latest = _icon.updatedAt;
    if (_colour.updatedAt > latest) latest = _colour.updatedAt;
    if (_notes.updatedAt > latest) latest = _notes.updatedAt;
    return latest;
  }

  static const _schemaHash = 1667712034;

  @override
  Uint8List toCbor() => encodeRecord(
    schemaHash: _schemaHash,
    id: id,
    fields: crdtFields,
    deletedField: _deleted,
    unknownFields: _unknownFields,
  );

  static $CrdtPositionLike fromCbor(Uint8List bytes) {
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

    return $CrdtPositionLike._withUnknown(
      id: (decodeString)(payload.id),
      name: decodeLwwField<String>(
        payload.fields[0],
        decodeString,
        context: 'PositionLike.name',
      ),
      assignments: decodePnCounterField(payload.fields[1]),
      tags: decodeOrSetField<String>(payload.fields[2], decodeString),
      icon: decodeLwwField<String?>(
        payload.fields[3],
        (v) => decodeNullable(v, decodeString),
        context: 'PositionLike.icon',
      ),
      colour: decodeLwwField<String>(
        payload.fields[4],
        decodeString,
        absent: () => 'grey',
        context: 'PositionLike.colour',
      ),
      notes: decodeLwwField<List<String>>(
        payload.fields[5],
        (v) => decodeList(v, decodeString),
        absent: () => [],
        context: 'PositionLike.notes',
      ),
      deleted: decodeLwwField<bool>(
        payload.fields[-1],
        decodeBool,
        absent: () => false,
        context: 'PositionLike.deleted',
      ),
      unknownFields: unknownFields,
    );
  }

  $CrdtPositionLike merge($CrdtPositionLike other) {
    assert(id == other.id, 'Cannot merge records with different IDs');
    return $CrdtPositionLike._(
      id: id,
      name: _name.merge(other._name),
      assignments: _assignments.merge(other._assignments),
      tags: _tags.merge(other._tags),
      icon: _icon.merge(other._icon),
      colour: _colour.merge(other._colour),
      notes: _notes.merge(other._notes),
      deleted: _deleted.merge(other._deleted),
    );
  }

  String debugDump() {
    final sb = StringBuffer('\$CrdtPositionLike {\n');
    sb.writeln('  id: $id');
    sb.writeln('  isDeleted: $isDeleted (${_deleted.updatedAt})');
    sb.writeln('  name: $name (${_name.updatedAt})');
    sb.writeln(
      '  assignments: $assignments (inc: ${_assignments.increments}, dec: ${_assignments.decrements})',
    );
    sb.writeln('  tags: $tags (${_tags.tombstones.length} tombstoned)');
    sb.writeln('  icon: $icon (${_icon.updatedAt})');
    sb.writeln('  colour: $colour (${_colour.updatedAt})');
    sb.writeln('  notes: $notes (${_notes.updatedAt})');
    sb.writeln('}');
    return sb.toString();
  }

  List<FieldDiff> diff($CrdtPositionLike other) {
    final diffs = <FieldDiff>[];
    if (_name != other._name) {
      final merged = _name.merge(other._name);
      diffs.add(
        FieldDiff(
          fieldName: 'name',
          localValue: name,
          remoteValue: other.name,
          resolution: merged == _name ? 'local' : 'remote',
        ),
      );
    }
    if (_assignments != other._assignments) {
      diffs.add(
        FieldDiff(
          fieldName: 'assignments',
          localValue: assignments,
          remoteValue: other.assignments,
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
    if (_icon != other._icon) {
      final merged = _icon.merge(other._icon);
      diffs.add(
        FieldDiff(
          fieldName: 'icon',
          localValue: icon,
          remoteValue: other.icon,
          resolution: merged == _icon ? 'local' : 'remote',
        ),
      );
    }
    if (_colour != other._colour) {
      final merged = _colour.merge(other._colour);
      diffs.add(
        FieldDiff(
          fieldName: 'colour',
          localValue: colour,
          remoteValue: other.colour,
          resolution: merged == _colour ? 'local' : 'remote',
        ),
      );
    }
    if (_notes != other._notes) {
      final merged = _notes.merge(other._notes);
      diffs.add(
        FieldDiff(
          fieldName: 'notes',
          localValue: notes,
          remoteValue: other.notes,
          resolution: merged == _notes ? 'local' : 'remote',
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
      other is $CrdtPositionLike &&
          id == other.id &&
          _name == other._name &&
          _assignments == other._assignments &&
          _tags == other._tags &&
          _icon == other._icon &&
          _colour == other._colour &&
          _notes == other._notes &&
          _deleted == other._deleted;

  @override
  int get hashCode => Object.hash(
    id,
    _name,
    _assignments,
    _tags,
    _icon,
    _colour,
    _notes,
    _deleted,
  );

  @override
  String toString() {
    return '\$CrdtPositionLike(id: $id, name: $name, assignments: $assignments, tags: $tags, icon: $icon, colour: $colour, notes: $notes, isDeleted: $isDeleted)';
  }
}

class _$CrdtPositionLikeMutator {
  final HlcTimestamp _ts;
  LwwField<String> _name;
  PnCounterField _assignments;
  OrSetField<String> _tags;
  LwwField<String?> _icon;
  LwwField<String> _colour;
  LwwField<List<String>> _notes;

  _$CrdtPositionLikeMutator(
    this._ts, {
    required LwwField<String> name,
    required PnCounterField assignments,
    required OrSetField<String> tags,
    required LwwField<String?> icon,
    required LwwField<String> colour,
    required LwwField<List<String>> notes,
  }) : _name = name,
       _assignments = assignments,
       _tags = tags,
       _icon = icon,
       _colour = colour,
       _notes = notes;

  set name(String value) {
    _name = _name.withValue(value, _ts);
  }

  String get name => _name.value;

  _PnCounterProxy get assignments =>
      _PnCounterProxy(() => _assignments, (v) => _assignments = v, _ts);

  _OrSetProxy<String> get tags =>
      _OrSetProxy(() => _tags, (v) => _tags = v, _ts);

  set icon(String? value) {
    _icon = _icon.withValue(value, _ts);
  }

  String? get icon => _icon.value;

  set colour(String value) {
    _colour = _colour.withValue(value, _ts);
  }

  String get colour => _colour.value;

  set notes(List<String> value) {
    _notes = _notes.withValue(value, _ts);
  }

  List<String> get notes => _notes.value;
}

extension $CrdtPositionLikeFactory on $CrdtPositionLike {
  static $CrdtPositionLike create(
    CrdtContext ctx, {
    required String id,
    required String name,
    String? icon,
    required String colour,
    required List<String> notes,
  }) {
    final ts = ctx.tick();
    return $CrdtPositionLike._(
      id: id,
      name: LwwField(name, ts),
      assignments: const PnCounterField(),
      tags: const OrSetField(),
      icon: LwwField(icon, ts),
      colour: LwwField(colour, ts),
      notes: LwwField(notes, ts),
      deleted: LwwField(false, ts),
    );
  }
}

extension $CrdtPositionLikeMutation on CrdtContext {
  $CrdtPositionLike mutatePositionLike(
    $CrdtPositionLike record,
    void Function(_$CrdtPositionLikeMutator) fn,
  ) {
    final ts = tick();
    final mutator = _$CrdtPositionLikeMutator(
      ts,
      name: record._name,
      assignments: record._assignments,
      tags: record._tags,
      icon: record._icon,
      colour: record._colour,
      notes: record._notes,
    );
    fn(mutator);
    return $CrdtPositionLike._(
      id: record.id,
      name: mutator._name,
      assignments: mutator._assignments,
      tags: mutator._tags,
      icon: mutator._icon,
      colour: mutator._colour,
      notes: mutator._notes,
      deleted: record._deleted,
    );
  }

  $CrdtPositionLike softDeletePositionLike($CrdtPositionLike record) {
    final ts = tick();
    return $CrdtPositionLike._(
      id: record.id,
      name: record._name,
      assignments: record._assignments,
      tags: record._tags,
      icon: record._icon,
      colour: record._colour,
      notes: record._notes,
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
