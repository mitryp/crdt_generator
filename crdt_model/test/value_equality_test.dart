import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

void main() {
  group('structural value equality for collection-typed fields', () {
    test(
      'two LwwField<List<String>> with equal contents and timestamps are equal',
      () {
        const ts = HlcTimestamp(1, 0, 'node-a');
        final a = LwwField<List<String>>(['x', 'y'], ts);
        final b = LwwField<List<String>>(['x', 'y'], ts);

        expect(identical(a.value, b.value), isFalse);
        expect(a, b);
        expect(a.hashCode, b.hashCode);
      },
    );

    test(
      'two LwwField<Map<String, int>> with equal contents and timestamps are equal',
      () {
        const ts = HlcTimestamp(1, 0, 'node-a');
        final a = LwwField<Map<String, int>>({'x': 1, 'y': 2}, ts);
        final b = LwwField<Map<String, int>>({'y': 2, 'x': 1}, ts);

        expect(a, b);
        expect(a.hashCode, b.hashCode);
      },
    );

    test(
      'two LwwField<Set<String>> with equal contents and timestamps are equal '
      'regardless of insertion order',
      () {
        const ts = HlcTimestamp(1, 0, 'node-a');
        final a = LwwField<Set<String>>({'x', 'y'}, ts);
        final b = LwwField<Set<String>>({'y', 'x'}, ts);

        expect(a, b);
        expect(a.hashCode, b.hashCode);
      },
    );

    test(
      'nested List<List<int>> with equal contents and timestamps are equal',
      () {
        const ts = HlcTimestamp(1, 0, 'node-a');
        final a = LwwField<List<List<int>>>([
          [1, 2],
          [3],
        ], ts);
        final b = LwwField<List<List<int>>>([
          [1, 2],
          [3],
        ], ts);

        expect(a, b);
        expect(a.hashCode, b.hashCode);
      },
    );

    test('LwwField<List<String>> with different contents are not equal', () {
      const ts = HlcTimestamp(1, 0, 'node-a');
      final a = LwwField<List<String>>(['x', 'y'], ts);
      final b = LwwField<List<String>>(['x', 'z'], ts);

      expect(a, isNot(b));
    });

    test('LwwField<List<String>> order matters (not unordered like Set)', () {
      const ts = HlcTimestamp(1, 0, 'node-a');
      final a = LwwField<List<String>>(['x', 'y'], ts);
      final b = LwwField<List<String>>(['y', 'x'], ts);

      expect(a, isNot(b));
    });

    test(
      'decoding the same record twice produces equal LwwField<List<String>> values',
      () {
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

        final decoded1 = decodeLwwField<List<String>>(
          decodePayload(bytes).fields[0]!,
          (v) => decodeList(v, decodeString),
        );
        final decoded2 = decodeLwwField<List<String>>(
          decodePayload(bytes).fields[0]!,
          (v) => decodeList(v, decodeString),
        );

        expect(identical(decoded1.value, decoded2.value), isFalse);
        expect(decoded1, decoded2);
        expect(decoded1.hashCode, decoded2.hashCode);
      },
    );
  });
}
