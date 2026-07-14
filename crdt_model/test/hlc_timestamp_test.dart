import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

void main() {
  group('HlcTimestamp', () {
    test('zero constant', () {
      expect(HlcTimestamp.zero.logicalTimeUs, 0);
      expect(HlcTimestamp.zero.counter, 0);
      expect(HlcTimestamp.zero.nodeId, '');
    });

    test('equality', () {
      const a = HlcTimestamp(100, 1, 'node-a');
      const b = HlcTimestamp(100, 1, 'node-a');
      const c = HlcTimestamp(100, 2, 'node-a');

      expect(a, equals(b));
      expect(a, isNot(equals(c)));
      expect(a.hashCode, b.hashCode);
    });

    test('comparison by logical time', () {
      const earlier = HlcTimestamp(100, 0, 'a');
      const later = HlcTimestamp(200, 0, 'a');

      expect(earlier < later, isTrue);
      expect(later > earlier, isTrue);
      expect(earlier <= later, isTrue);
      expect(later >= earlier, isTrue);
    });

    test('comparison by counter when time equal', () {
      const a = HlcTimestamp(100, 1, 'a');
      const b = HlcTimestamp(100, 2, 'a');

      expect(a < b, isTrue);
    });

    test('comparison by nodeId when time and counter equal', () {
      const a = HlcTimestamp(100, 1, 'a');
      const b = HlcTimestamp(100, 1, 'b');

      expect(a < b, isTrue);
    });

    test('toString', () {
      const ts = HlcTimestamp(1000, 3, 'node-1');
      expect(ts.toString(), 'HlcTimestamp(1000:3@node-1)');
    });
  });
}
