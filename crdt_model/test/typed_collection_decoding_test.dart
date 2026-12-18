import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

void main() {
  group('typed collection decoding', () {
    test('decodeDartValue cannot rebuild a typed collection from T alone', () {
      final encoded = encodeDartValue(<String>['a', 'b']);
      expect(() => decodeDartValue<List<String>>(encoded), throwsArgumentError);
    });

    test('decodeList rebuilds a List<String> with the right static type', () {
      final encoded = encodeDartValue(<String>['a', 'b']);
      final decoded = decodeList(encoded, decodeString);
      expect(decoded, isA<List<String>>());
      expect(decoded, ['a', 'b']);
    });

    test('decodeSet rebuilds a Set<int> with the right static type', () {
      final encoded = encodeDartValue(<int>{1, 2, 3});
      final decoded = decodeSet(encoded, decodeInt);
      expect(decoded, isA<Set<int>>());
      expect(decoded, {1, 2, 3});
    });

    test(
      'decodeMap rebuilds a Map<String, int> with the right static type',
      () {
        final encoded = encodeDartValue(<String, int>{'a': 1, 'b': 2});
        final decoded = decodeMap(encoded, decodeInt);
        expect(decoded, isA<Map<String, int>>());
        expect(decoded, {'a': 1, 'b': 2});
      },
    );

    test('decodeNullable passes through null and decodes otherwise', () {
      expect(decodeNullable<int>(encodeDartValue(null), decodeInt), isNull);
      expect(decodeNullable<int>(encodeDartValue(5), decodeInt), 5);
    });

    test('nested List<List<int>> round-trips with the right static type', () {
      final value = <List<int>>[
        [1, 2],
        [3],
      ];
      final encoded = encodeDartValue(value);
      final decoded = decodeList<List<int>>(
        encoded,
        (e) => decodeList(e, decodeInt),
      );
      expect(decoded, isA<List<List<int>>>());
      expect(decoded, value);
    });

    test('decodeLwwField with an explicit decoder decodes List<String>', () {
      const ts = HlcTimestamp(1, 0, 'node-a');
      final fields = <int, CrdtField<Object?>>{
        0: LwwField<List<String>>(['x', 'y'], ts),
      };
      const deleted = LwwField<bool>(false, ts);

      final bytes = encodeRecord(
        schemaHash: 1,
        id: 'id',
        fields: fields,
        deletedField: deleted,
      );

      final payload = decodePayload(bytes);
      final decoded = decodeLwwField<List<String>>(
        payload.fields[0]!,
        (v) => decodeList(v, decodeString),
      );
      expect(decoded.value, isA<List<String>>());
      expect(decoded.value, ['x', 'y']);
    });

    test(
      'decodeLwwField with an explicit decoder decodes a nullable List<String>?',
      () {
        const ts = HlcTimestamp(1, 0, 'node-a');
        final fields = <int, CrdtField<Object?>>{
          0: LwwField<List<String>?>(null, ts),
        };
        const deleted = LwwField<bool>(false, ts);

        final bytes = encodeRecord(
          schemaHash: 1,
          id: 'id',
          fields: fields,
          deletedField: deleted,
        );

        final payload = decodePayload(bytes);
        final decoded = decodeLwwField<List<String>?>(
          payload.fields[0]!,
          (v) => decodeNullable(v, (v) => decodeList(v, decodeString)),
        );
        expect(decoded.value, isNull);
      },
    );

    test(
      'decodeOrSetField with an explicit decoder decodes scalar elements',
      () {
        // OR-set elements must be scalar (the generator rejects collection
        // element types at build time, since Set/Map membership relies on
        // the element's own ==/hashCode); this only exercises the optional
        // decoder parameter on a supported, scalar element type.
        const ts1 = HlcTimestamp(100, 0, 'a');
        final orSet = OrSetField<int>({
          42: {ts1},
        });
        const deleted = LwwField<bool>(false, ts1);
        final fields = <int, CrdtField<Object?>>{0: orSet};

        final bytes = encodeRecord(
          schemaHash: 1,
          id: 'set-1',
          fields: fields,
          deletedField: deleted,
        );

        final payload = decodePayload(bytes);
        final decoded = decodeOrSetField<int>(payload.fields[0]!, decodeInt);
        expect(decoded.value, {42});
      },
    );

    test(
      'decodeLwwField falls back to decodeDartValue for scalar T with no decoder',
      () {
        const ts = HlcTimestamp(1, 0, 'node-a');
        final fields = <int, CrdtField<Object?>>{0: LwwField<String>('x', ts)};
        const deleted = LwwField<bool>(false, ts);

        final bytes = encodeRecord(
          schemaHash: 1,
          id: 'id',
          fields: fields,
          deletedField: deleted,
        );

        final payload = decodePayload(bytes);
        final decoded = decodeLwwField<String>(payload.fields[0]!);
        expect(decoded.value, 'x');
      },
    );
  });
}
