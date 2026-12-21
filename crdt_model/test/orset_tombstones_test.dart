import 'package:cbor/cbor.dart';
import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

CborValue _oldFormatOrSet(
  Map<String, List<HlcTimestamp>> elements,
  List<HlcTimestamp> tombstones,
) => CborMap({
  CborSmallInt(0): CborMap({
    for (final e in elements.entries)
      CborString(e.key): CborList(e.value.map(encodeTimestamp).toList()),
  }),
  CborSmallInt(2): CborList(tombstones.map(encodeTimestamp).toList()),
});

void main() {
  const t1 = HlcTimestamp(100, 0, 'a');
  const t2 = HlcTimestamp(200, 0, 'b');
  const t3 = HlcTimestamp(300, 0, 'a');
  const empty = OrSetField<String>();

  group('OrSetField tombstones are per element', () {
    test('removing one element of a batch add keeps its siblings', () {
      // addAll({'a', 'b'}) in one mutation: both elements carry t1.
      final batch = empty.add('a', t1).add('b', t1);

      expect(batch.remove('b', t2).value, {'a'});
    });

    test('remove in the same mutation as an add keeps the added sibling', () {
      // 'b' already carries t1; the mutation adds 'a' with t1 and removes 'b'.
      final mutated = empty.add('b', t1).add('a', t1).remove('b', t1);

      expect(mutated.value, {'a'});
    });

    test('merging a replica that removed one element keeps its siblings', () {
      final replicaA = empty.add('a', t1).add('b', t1);
      final replicaB = replicaA.remove('b', t2);

      expect(replicaA.merge(replicaB).value, {'a'});
      expect(replicaB.merge(replicaA).value, {'a'});
    });

    test('a concurrent add of a removed element still wins after the fix', () {
      final nodeA = empty.add('a', t1).add('b', t1);
      final removedElsewhere = nodeA.remove('b', t2);
      final concurrentAdd = nodeA.add('b', t3);

      expect(removedElsewhere.merge(concurrentAdd).value, {'a', 'b'});
    });

    test('round-trip through the wire keeps per-element tombstones', () {
      final replica = empty.add('a', t1).add('b', t1).remove('b', t2);
      final bytes = encodeRecord(
        schemaHash: 1,
        id: 'r',
        fields: <int, CrdtField<Object?>>{0: replica},
        deletedField: const LwwField(false, t2),
      );

      final decoded = decodeOrSetField<String>(
        decodePayload(bytes).fields[0],
        decodeString,
      );

      expect(decoded.value, {'a'});
      expect(decoded.merge(empty.add('a', t1).add('b', t1)).value, {'a'});
    });
  });

  group('OrSetField old wire format (flat tombstone list)', () {
    test('a flat tombstone hides every element that carries its token', () {
      // Old meaning: t1 is dead, so both 'a' and 'b' (which carry it) are gone.
      final decoded = decodeOrSetField<String>(
        _oldFormatOrSet(
          {
            'a': [t1],
            'b': [t1],
          },
          [t1],
        ),
        decodeString,
      );

      expect(decoded.value, isEmpty);
    });

    test(
      'a flat tombstone leaves an element alive through its other token',
      () {
        // Old meaning: 'a' still has live t2; t1 only hides it through t1.
        final decoded = decodeOrSetField<String>(
          _oldFormatOrSet(
            {
              'a': [t1, t2],
              'b': [t2],
            },
            [t1],
          ),
          decodeString,
        );

        expect(decoded.value, {'a', 'b'});
      },
    );

    test(
      'decoded old data merges with a stale replica without resurrecting',
      () {
        final decoded = decodeOrSetField<String>(
          _oldFormatOrSet(
            {
              'a': [t1],
            },
            [t1],
          ),
          decodeString,
        );
        final stale = empty.add('a', t1);

        expect(decoded.merge(stale).value, isEmpty);
      },
    );

    test('re-encoding old data and decoding again keeps its value', () {
      final decoded = decodeOrSetField<String>(
        _oldFormatOrSet(
          {
            'a': [t1, t2],
            'b': [t1],
          },
          [t1],
        ),
        decodeString,
      );
      final bytes = encodeRecord(
        schemaHash: 1,
        id: 'r',
        fields: <int, CrdtField<Object?>>{0: decoded},
        deletedField: const LwwField(false, t2),
      );
      final again = decodeOrSetField<String>(
        decodePayload(bytes).fields[0],
        decodeString,
      );

      expect(again.value, {'a'});
    });
  });
}
