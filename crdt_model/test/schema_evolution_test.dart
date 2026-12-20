import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

// A payload lacks a field's index when it was written before that field
// existed. These tests pass `null` to the decode*Field functions to simulate
// that, as the generated `fromCbor` does for a missing `payload.fields[idx]`.
void main() {
  group('schema evolution: field missing from the payload', () {
    group('LWW', () {
      test('nullable field decodes to null at HlcTimestamp.zero', () {
        final decoded = decodeLwwField<String?>(
          null,
          (v) => decodeNullable(v, decodeString),
        );
        expect(decoded.value, isNull);
        expect(decoded.updatedAt, HlcTimestamp.zero);
      });

      test('non-nullable field with no default throws, naming the field', () {
        expect(
          () => decodeLwwField<String>(
            null,
            decodeString,
            context: 'PositionRecord.label',
          ),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              allOf(contains('PositionRecord'), contains('label')),
            ),
          ),
        );
      });

      test('absent field takes the absent() fallback at HlcTimestamp.zero', () {
        final decoded = decodeLwwField<String>(
          null,
          decodeString,
          absent: () => 'untitled',
        );
        expect(decoded.value, 'untitled');
        expect(decoded.updatedAt, HlcTimestamp.zero);
      });

      test('absent() fallback takes precedence over null for a nullable T', () {
        final decoded = decodeLwwField<List<String>?>(
          null,
          (v) => decodeNullable(v, (v) => decodeList(v, decodeString)),
          absent: () => const ['default'],
        );
        expect(decoded.value, ['default']);
      });

      test('absent nullable field converges with a real write regardless of '
          'merge order', () {
        const realTs = HlcTimestamp(100, 0, 'node-a');
        final absent = decodeLwwField<String?>(
          null,
          (v) => decodeNullable(v, decodeString),
        );
        const real = LwwField<String?>('icon-name', realTs);

        expect(absent.merge(real), real);
        expect(real.merge(absent), real);
      });
    });

    group('PnCounter', () {
      test('decodes to an empty counter', () {
        final decoded = decodePnCounterField(null);
        expect(decoded.value, 0);
        expect(decoded.increments, isEmpty);
        expect(decoded.decrements, isEmpty);
        expect(decoded.updatedAt, isNull);
      });

      test('converges with a real write regardless of merge order', () {
        const ts = HlcTimestamp(100, 0, 'node-a');
        final absent = decodePnCounterField(null);
        const real = PnCounterField(increments: {'node-a': 3}, updatedAt: ts);

        expect(absent.merge(real), real);
        expect(real.merge(absent), real);
      });
    });

    group('OrSet', () {
      test('decodes to an empty set with no tombstones', () {
        final decoded = decodeOrSetField<String>(null, decodeString);
        expect(decoded.value, isEmpty);
        expect(decoded.elements, isEmpty);
        expect(decoded.tombstones, isEmpty);
      });

      test('converges with a real write regardless of merge order', () {
        const ts = HlcTimestamp(100, 0, 'node-a');
        final absent = decodeOrSetField<String>(null, decodeString);
        final real = OrSetField<String>({
          'tag': {ts},
        });

        expect(absent.merge(real), real);
        expect(real.merge(absent), real);
      });
    });
  });
}
