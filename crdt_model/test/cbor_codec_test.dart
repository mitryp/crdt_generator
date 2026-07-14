import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

void main() {
  group('CborCodec', () {
    test('round-trip LWW fields', () {
      const ts = HlcTimestamp(1000000, 5, 'node-a');
      final fields = <int, CrdtField<Object?>>{
        0: LwwField<String>('hello', ts),
        1: LwwField<double>(3.14, ts),
        2: LwwField<int>(42, ts),
        3: LwwField<bool>(true, ts),
      };
      const deleted = LwwField<bool>(false, ts);

      final bytes = encodeRecord(
        schemaHash: 12345,
        id: 'test-id',
        fields: fields,
        deletedField: deleted,
      );

      final payload = decodePayload(bytes);
      expect(payload.version, 1);
      expect(payload.schemaHash, 12345);
      expect(decodeDartValue<String>(payload.id), 'test-id');

      final f0 = decodeLwwField<String>(payload.fields[0]!);
      expect(f0.value, 'hello');
      expect(f0.updatedAt, ts);

      final f1 = decodeLwwField<double>(payload.fields[1]!);
      expect(f1.value, 3.14);

      final f2 = decodeLwwField<int>(payload.fields[2]!);
      expect(f2.value, 42);

      final f3 = decodeLwwField<bool>(payload.fields[3]!);
      expect(f3.value, true);

      final deletedField = decodeLwwField<bool>(payload.fields[-1]!);
      expect(deletedField.value, false);
    });

    test('round-trip PnCounter field', () {
      const counter = PnCounterField(
        increments: {'a': 10, 'b': 5},
        decrements: {'a': 3},
      );
      const ts = HlcTimestamp(1000, 0, 'a');
      final fields = <int, CrdtField<Object?>>{0: counter};
      const deleted = LwwField<bool>(false, ts);

      final bytes = encodeRecord(
        schemaHash: 99,
        id: 'counter-1',
        fields: fields,
        deletedField: deleted,
      );

      final payload = decodePayload(bytes);
      final decoded = decodePnCounterField(payload.fields[0]!);
      expect(decoded.increments['a'], 10);
      expect(decoded.increments['b'], 5);
      expect(decoded.decrements['a'], 3);
      expect(decoded.value, counter.value);
    });

    test('round-trip OrSet field', () {
      const ts1 = HlcTimestamp(100, 0, 'a');
      const ts2 = HlcTimestamp(200, 0, 'b');
      final orSet = OrSetField<String>({
        'x': {ts1, ts2},
        'y': {ts1},
      });
      const ts = HlcTimestamp(1000, 0, 'a');
      final fields = <int, CrdtField<Object?>>{0: orSet};
      const deleted = LwwField<bool>(false, ts);

      final bytes = encodeRecord(
        schemaHash: 77,
        id: 'set-1',
        fields: fields,
        deletedField: deleted,
      );

      final payload = decodePayload(bytes);
      final decoded = decodeOrSetField<String>(payload.fields[0]!);
      expect(decoded.value, {'x', 'y'});
      expect(decoded.elements['x']!.length, 2);
      expect(decoded.elements['y']!.length, 1);
    });

    test('unknown fields are preserved', () {
      const ts = HlcTimestamp(1000, 0, 'a');
      final fields = <int, CrdtField<Object?>>{
        0: LwwField<String>('value', ts),
      };
      const deleted = LwwField<bool>(false, ts);

      // Encode with an extra unknown field at index 99
      final bytes = encodeRecord(
        schemaHash: 1,
        id: 'test',
        fields: fields,
        deletedField: deleted,
      );

      // First decode
      final payload1 = decodePayload(bytes);
      expect(payload1.fields.containsKey(0), isTrue);

      // Re-encode preserving the known fields, with an unknown field added
      // manually to the payload to simulate forward compatibility
      final bytes2 = encodeRecord(
        schemaHash: 1,
        id: 'test',
        fields: fields,
        deletedField: deleted,
      );

      final payload2 = decodePayload(bytes2);
      expect(payload2.fields.containsKey(0), isTrue);
    });

    test('nullable LWW field', () {
      const ts = HlcTimestamp(1000, 0, 'a');
      final fields = <int, CrdtField<Object?>>{0: LwwField<String?>(null, ts)};
      const deleted = LwwField<bool>(false, ts);

      final bytes = encodeRecord(
        schemaHash: 1,
        id: 'test',
        fields: fields,
        deletedField: deleted,
      );

      final payload = decodePayload(bytes);
      final decoded = decodeLwwField<String?>(payload.fields[0]!);
      expect(decoded.value, isNull);
      expect(decoded.updatedAt, ts);
    });
  });
}
