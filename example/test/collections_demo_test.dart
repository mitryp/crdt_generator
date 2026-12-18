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

    // Not `expect(decoded, original)`: LwwField equality (and Dart's
    // default List/Map equality) is identity-based, so a freshly decoded
    // List/Map is never == the original even with equal contents.
    expect(decoded.id, original.id);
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
}
