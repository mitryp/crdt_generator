import 'package:crdt_example/collections_demo.dart';
import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

void main() {
  late CrdtContext ctx;

  setUp(() {
    ctx = CrdtContext(nodeId: 'node-a', clock: Hlc('node-a', nowUs: () => 1));
  });

  test('CollectionsDemo round-trips @lww collection fields through CBOR '
      'with the right static types', () {
    final original = $CrdtCollectionsDemoFactory.create(
      ctx,
      id: 'demo-1',
      tags: ['a', 'b'],
      counts: {'x': 1, 'y': 2},
      maybeTags: null,
      matrix: [
        [1, 2],
        [3],
      ],
    );

    final bytes = original.toCbor();
    final decoded = $CrdtCollectionsDemo.fromCbor(bytes);

    expect(decoded.tags, isA<List<String>>());
    expect(decoded.tags, ['a', 'b']);

    expect(decoded.counts, isA<Map<String, int>>());
    expect(decoded.counts, {'x': 1, 'y': 2});

    expect(decoded.maybeTags, isNull);

    expect(decoded.matrix, isA<List<List<int>>>());
    expect(decoded.matrix, [
      [1, 2],
      [3],
    ]);

    // LwwField (and the generated record) compare collection values
    // structurally now, so a freshly decoded record with equal contents is
    // == the original even though every List/Map inside it is a distinct
    // instance.
    expect(identical(decoded.tags, original.tags), isFalse);
    expect(decoded, original);
    expect(decoded.hashCode, original.hashCode);
  });

  test('@lww DateTime? and Duration? fields round-trip through CBOR', () {
    // Local, not UTC: the wire format only carries the epoch instant, and
    // DateTime.== also checks isUtc, so a .utc() value would decode unequal.
    final reminderAt = DateTime(2024, 3, 1, 9, 30);
    const snooze = Duration(minutes: 15);

    final original = $CrdtCollectionsDemoFactory.create(
      ctx,
      id: 'demo-reminder',
      tags: [],
      counts: {},
      maybeTags: null,
      matrix: [],
      reminderAt: reminderAt,
      snooze: snooze,
    );

    final decoded = $CrdtCollectionsDemo.fromCbor(original.toCbor());

    expect(decoded.reminderAt, isA<DateTime>());
    expect(decoded.reminderAt, reminderAt);

    expect(decoded.snooze, isA<Duration>());
    expect(decoded.snooze, snooze);

    expect(decoded, original);
  });

  test('null DateTime? and Duration? fields round-trip too', () {
    final original = $CrdtCollectionsDemoFactory.create(
      ctx,
      id: 'demo-no-reminder',
      tags: [],
      counts: {},
      maybeTags: null,
      matrix: [],
      reminderAt: null,
      snooze: null,
    );

    final decoded = $CrdtCollectionsDemo.fromCbor(original.toCbor());

    expect(decoded.reminderAt, isNull);
    expect(decoded.snooze, isNull);
  });

  test('a non-null maybeTags round-trips too', () {
    final original = $CrdtCollectionsDemoFactory.create(
      ctx,
      id: 'demo-2',
      tags: [],
      counts: {},
      maybeTags: ['z'],
      matrix: [],
    );

    final decoded = $CrdtCollectionsDemo.fromCbor(original.toCbor());

    expect(decoded.maybeTags, isA<List<String>>());
    expect(decoded.maybeTags, ['z']);
  });

  test(
    'decoding the same record twice produces equal, equal-hashing records',
    () {
      final original = $CrdtCollectionsDemoFactory.create(
        ctx,
        id: 'demo-3',
        tags: ['a', 'b'],
        counts: {'x': 1},
        maybeTags: null,
        matrix: [
          [1],
        ],
      );
      final bytes = original.toCbor();

      final decoded1 = $CrdtCollectionsDemo.fromCbor(bytes);
      final decoded2 = $CrdtCollectionsDemo.fromCbor(bytes);

      expect(identical(decoded1, decoded2), isFalse);
      expect(decoded1, decoded2);
      expect(decoded1.hashCode, decoded2.hashCode);
    },
  );

  test('diff() reports no change between two records with equal collection '
      'contents, even as distinct List/Map instances', () {
    final original = $CrdtCollectionsDemoFactory.create(
      ctx,
      id: 'demo-4',
      tags: ['a', 'b'],
      counts: {'x': 1},
      maybeTags: null,
      matrix: [
        [1],
      ],
    );

    final decoded = $CrdtCollectionsDemo.fromCbor(original.toCbor());

    expect(original.diff(decoded), isEmpty);
  });
}
