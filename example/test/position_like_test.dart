import 'package:cbor/cbor.dart';
import 'package:crdt_example/position_like.dart';
import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

const _fieldsKey = 3;

/// Rewrites the fields map of an encoded record. Used to simulate payloads
/// written by an older schema (fields missing) or a newer one (extra fields).
Uint8List _rewriteFields(
  Uint8List bytes,
  Map<CborValue, CborValue> Function(Map<CborValue, CborValue> fields) rewrite,
) {
  final root = cbor.decode(bytes) as CborMap;
  final fields = root[CborSmallInt(_fieldsKey)] as CborMap;
  final rewritten = CborMap({
    for (final entry in root.entries)
      entry.key:
          entry.key == CborSmallInt(_fieldsKey)
              ? CborMap(rewrite(fields))
              : entry.value,
  });
  return Uint8List.fromList(cbor.encode(rewritten));
}

/// Drops the given field indices, as if the record predates those fields.
Uint8List _withoutFields(Uint8List bytes, List<int> indices) => _rewriteFields(
  bytes,
  (fields) => {
    for (final entry in fields.entries)
      if (!indices.contains((entry.key as CborInt).toInt()))
        entry.key: entry.value,
  },
);

void main() {
  late CrdtContext nodeA;
  late CrdtContext nodeB;

  setUp(() {
    nodeA = CrdtContext(nodeId: 'node-a', clock: Hlc('node-a', nowUs: () => 1));
    nodeB = CrdtContext(nodeId: 'node-b', clock: Hlc('node-b', nowUs: () => 1));
  });

  $CrdtPositionLike create(CrdtContext ctx, {String? icon}) =>
      $CrdtPositionLikeFactory.create(
        ctx,
        id: 'pos-1',
        name: 'Main vocal',
        icon: icon,
        colour: 'grey',
        notes: const [],
      );

  group('payload written before the newer fields existed', () {
    // Indices 3 (icon), 4 (colour) and 5 (notes) were added after release.
    final newFieldIndices = [3, 4, 5];

    test('missing fields decode as absent', () {
      final original = create(nodeA, icon: 'star');
      final old = $CrdtPositionLike.fromCbor(
        _withoutFields(original.toCbor(), newFieldIndices),
      );

      expect(old.name, 'Main vocal');
      expect(old.icon, isNull);
      expect(old.iconField.updatedAt, HlcTimestamp.zero);
      expect(old.colour, 'grey');
      expect(old.colourField.updatedAt, HlcTimestamp.zero);
      expect(old.notes, isEmpty);
      expect(old.notesField.updatedAt, HlcTimestamp.zero);
    });

    test('missing required field fails with a FormatException naming it', () {
      final withoutName = _withoutFields(create(nodeA).toCbor(), [0]);

      expect(
        () => $CrdtPositionLike.fromCbor(withoutName),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('PositionLike.name'),
          ),
        ),
      );
    });

    test('a new replica and an old replica converge in both merge orders', () {
      // The new replica sets fields that the old payload never carried.
      final newer = nodeA.mutatePositionLike(create(nodeA), (m) {
        m.icon = 'star';
        m.colour = 'red';
        m.notes = ['lead'];
      });
      final old = $CrdtPositionLike.fromCbor(
        _withoutFields(create(nodeB).toCbor(), newFieldIndices),
      );

      final newThenOld = newer.merge(old);
      final oldThenNew = old.merge(newer);

      expect(newThenOld, oldThenNew);
      expect(newThenOld.icon, 'star');
      expect(newThenOld.colour, 'red');
      expect(newThenOld.notes, ['lead']);
    });

    test('an older replica write without the fields loses to a real write '
        'in both merge orders', () {
      final newer = nodeA.mutatePositionLike(
        create(nodeA),
        (m) => m.icon = 'star',
      );
      final olderWrite = $CrdtPositionLike.fromCbor(
        _withoutFields(create(nodeB, icon: 'moon').toCbor(), [3]),
      );

      expect(newer.merge(olderWrite), olderWrite.merge(newer));
      expect(newer.merge(olderWrite).icon, 'star');
    });
  });

  test('unknown field indices are ignored and kept on re-encode', () {
    const unknownIndex = 9;
    final original = create(nodeA);
    final withUnknown = _rewriteFields(
      original.toCbor(),
      (fields) => {
        ...fields,
        CborSmallInt(unknownIndex): CborString('from a newer version'),
      },
    );

    final decoded = $CrdtPositionLike.fromCbor(withUnknown);

    expect(decoded, original);
    final reencoded = cbor.decode(decoded.toCbor()) as CborMap;
    final fields = reencoded[CborSmallInt(_fieldsKey)] as CborMap;
    expect(
      fields[CborSmallInt(unknownIndex)],
      CborString('from a newer version'),
    );
  });
}
