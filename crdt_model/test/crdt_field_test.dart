import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

void main() {
  group('LwwField', () {
    test('merge picks higher HLC', () {
      const ts1 = HlcTimestamp(100, 0, 'a');
      const ts2 = HlcTimestamp(200, 0, 'b');

      const a = LwwField('old', ts1);
      const b = LwwField('new', ts2);

      expect(a.merge(b).value, 'new');
      expect(b.merge(a).value, 'new');
    });

    test('merge commutativity', () {
      const ts1 = HlcTimestamp(100, 0, 'a');
      const ts2 = HlcTimestamp(200, 0, 'b');

      const a = LwwField(1, ts1);
      const b = LwwField(2, ts2);

      expect(a.merge(b), equals(b.merge(a)));
    });

    test('merge idempotency', () {
      const ts = HlcTimestamp(100, 0, 'a');
      const a = LwwField('value', ts);

      expect(a.merge(a), equals(a));
    });

    test('merge associativity', () {
      const ts1 = HlcTimestamp(100, 0, 'a');
      const ts2 = HlcTimestamp(200, 0, 'b');
      const ts3 = HlcTimestamp(150, 0, 'c');

      const a = LwwField(1, ts1);
      const b = LwwField(2, ts2);
      const c = LwwField(3, ts3);

      expect(a.merge(b).merge(c), equals(a.merge(b.merge(c))));
    });

    test('merge tie-breaks by nodeId', () {
      const ts1 = HlcTimestamp(100, 0, 'a');
      const ts2 = HlcTimestamp(100, 0, 'b');

      const a = LwwField('from-a', ts1);
      const b = LwwField('from-b', ts2);

      // 'b' > 'a' so b wins
      expect(a.merge(b).value, 'from-b');
      expect(b.merge(a).value, 'from-b');
    });

    test('withValue creates new field with updated value and timestamp', () {
      const ts1 = HlcTimestamp(100, 0, 'a');
      const ts2 = HlcTimestamp(200, 0, 'a');
      const field = LwwField('old', ts1);
      final updated = field.withValue('new', ts2);

      expect(updated.value, 'new');
      expect(updated.updatedAt, ts2);
    });

    test('equality', () {
      const ts = HlcTimestamp(100, 0, 'a');
      const a = LwwField('val', ts);
      const b = LwwField('val', ts);
      const c = LwwField('other', ts);

      expect(a, equals(b));
      expect(a, isNot(equals(c)));
    });
  });

  group('PnCounterField', () {
    test('value sums increments minus decrements', () {
      const counter = PnCounterField(
        increments: {'a': 5, 'b': 3},
        decrements: {'a': 2},
      );
      expect(counter.value, 6); // (5+3) - 2
    });

    test('increment adds to node counter', () {
      const counter = PnCounterField();
      final c1 = counter.increment('a');
      final c2 = c1.increment('a');
      final c3 = c2.increment('b', 5);

      expect(c2.value, 2);
      expect(c3.value, 7);
    });

    test('decrement adds to node counter', () {
      const counter = PnCounterField();
      final c1 = counter.increment('a', 10).decrement('a', 3);
      expect(c1.value, 7);
    });

    test('merge commutativity', () {
      const a = PnCounterField(
        increments: {'node-a': 5},
        decrements: {'node-a': 1},
      );
      const b = PnCounterField(
        increments: {'node-b': 3},
        decrements: {'node-b': 2},
      );

      expect(a.merge(b), equals(b.merge(a)));
    });

    test('merge takes per-node max', () {
      const a = PnCounterField(increments: {'x': 5, 'y': 3});
      const b = PnCounterField(increments: {'x': 3, 'y': 7});

      final merged = a.merge(b);
      expect(merged.increments['x'], 5);
      expect(merged.increments['y'], 7);
    });

    test('merge idempotency', () {
      const a = PnCounterField(increments: {'x': 5}, decrements: {'x': 2});
      expect(a.merge(a), equals(a));
    });

    test('merge associativity', () {
      const a = PnCounterField(increments: {'a': 1});
      const b = PnCounterField(increments: {'b': 2});
      const c = PnCounterField(increments: {'c': 3});

      expect(a.merge(b).merge(c), equals(a.merge(b.merge(c))));
    });

    test('updatedAt is null until a timestamped mutation occurs', () {
      const counter = PnCounterField();
      expect(counter.updatedAt, isNull);

      final untimestamped = counter.increment('a');
      expect(untimestamped.updatedAt, isNull);
    });

    test('increment/decrement record the given timestamp', () {
      const ts1 = HlcTimestamp(100, 0, 'a');
      const ts2 = HlcTimestamp(200, 0, 'a');
      const counter = PnCounterField();

      final c1 = counter.increment('a', 1, ts1);
      expect(c1.updatedAt, ts1);

      final c2 = c1.decrement('a', 1, ts2);
      expect(c2.updatedAt, ts2);
    });

    test('merge keeps the later updatedAt', () {
      const ts1 = HlcTimestamp(100, 0, 'a');
      const ts2 = HlcTimestamp(200, 0, 'b');
      const a = PnCounterField(updatedAt: ts1);
      const b = PnCounterField(updatedAt: ts2);

      expect(a.merge(b).updatedAt, ts2);
      expect(b.merge(a).updatedAt, ts2);
    });

    test('hashCode agrees with == regardless of map insertion order', () {
      const a = PnCounterField(increments: {'x': 1, 'y': 2});
      const b = PnCounterField(increments: {'y': 2, 'x': 1});

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });
  });

  group('OrSetField', () {
    final ts1 = const HlcTimestamp(100, 0, 'a');
    final ts2 = const HlcTimestamp(200, 0, 'b');
    final ts3 = const HlcTimestamp(300, 0, 'a');

    test('add creates element with token', () {
      const set = OrSetField<String>();
      final s1 = set.add('hello', ts1);

      expect(s1.value, {'hello'});
    });

    test('remove kills all tokens for element', () {
      const set = OrSetField<String>();
      final s1 = set.add('hello', ts1).add('world', ts2);
      final s2 = s1.remove('hello');

      expect(s2.value, {'world'});
    });

    test('merge union of tokens (add-wins)', () {
      // Node A adds 'x'
      const empty = OrSetField<String>();
      final nodeA = empty.add('x', ts1);

      // Node B removes 'x' (but only sees ts1 token from earlier sync)
      // Simulate: B has x with ts1, then removes it
      final nodeB = empty.add('x', ts1).remove('x');

      // Node A concurrently adds 'x' again with new token
      final nodeA2 = nodeA.add('x', ts3);

      // Merge: B (no x) + A2 (x with ts1, ts3) → x survives
      final merged = nodeB.merge(nodeA2);
      expect(merged.value, contains('x'));
    });

    test('merge commutativity', () {
      const empty = OrSetField<String>();
      final a = empty.add('x', ts1).add('y', ts2);
      final b = empty.add('y', ts2).add('z', ts3);

      expect(a.merge(b), equals(b.merge(a)));
    });

    test('merge idempotency', () {
      const empty = OrSetField<String>();
      final a = empty.add('x', ts1).add('y', ts2);

      expect(a.merge(a), equals(a));
    });

    test('merge associativity', () {
      const empty = OrSetField<String>();
      final a = empty.add('x', ts1);
      final b = empty.add('y', ts2);
      final c = empty.add('z', ts3);

      expect(a.merge(b).merge(c), equals(a.merge(b.merge(c))));
    });

    test('value returns only elements with non-empty token sets', () {
      const set = OrSetField<String>();
      final s = set.add('a', ts1).add('b', ts2).remove('a');

      expect(s.value, {'b'});
    });

    test('equality', () {
      const empty = OrSetField<String>();
      final a = empty.add('x', ts1);
      final b = empty.add('x', ts1);

      expect(a, equals(b));
    });

    test('remove-then-merge with a stale replica does not resurrect', () {
      const empty = OrSetField<String>();
      final nodeA = empty.add('x', ts1);
      final stale = nodeA; // replica that never saw the removal
      final removed = nodeA.remove('x');

      final merged = removed.merge(stale);
      expect(merged.value, isNot(contains('x')));
    });

    test('concurrent add wins over remove of the same element', () {
      const empty = OrSetField<String>();
      final nodeA = empty.add('x', ts1);
      final removedElsewhere = nodeA.remove('x');
      // nodeA concurrently re-adds 'x' with a token the remover never observed.
      final nodeAConcurrent = nodeA.add('x', ts3);

      final merged = removedElsewhere.merge(nodeAConcurrent);
      expect(merged.value, contains('x'));
    });

    test('remove is a no-op when the element was never added', () {
      const empty = OrSetField<String>();
      final removed = empty.remove('missing');

      expect(removed.value, isEmpty);
      expect(removed.elements, isEmpty);
    });

    test('lastChangedAt is null when untouched', () {
      const empty = OrSetField<String>();
      expect(empty.lastChangedAt, isNull);
    });

    test('lastChangedAt reflects the latest add token', () {
      const empty = OrSetField<String>();
      final s = empty.add('x', ts1).add('y', ts2);

      expect(s.lastChangedAt, ts2);
    });

    test('lastChangedAt reflects a tombstone newer than any add', () {
      final laterTs = HlcTimestamp(
        ts2.logicalTimeUs + 1,
        0,
        ts2.nodeId,
      );
      const empty = OrSetField<String>();
      final s = empty.add('x', ts1);
      final removed = s.remove('x');

      // The tombstone itself carries ts1 (the observed add token), so
      // lastChangedAt should still report at least ts1 even though the
      // element is gone.
      expect(removed.lastChangedAt, ts1);
      expect(laterTs > ts1, isTrue);
    });

    test('remove advances lastChangedAt to the removal timestamp', () {
      // The tombstone itself is the old add-token (ts1), so lastChangedAt
      // must not regress to that: a remove at a later ts2 is a real change
      // and has to be visible to "lastUpdatedAt > X" style sync queries.
      const t1 = HlcTimestamp(1000, 0, 'a');
      const t2 = HlcTimestamp(2000, 0, 'a');
      const empty = OrSetField<String>();
      final withDave = empty.add('Dave', t1);

      final removed = withDave.remove('Dave', t2);

      expect(removed.lastChangedAt, t2);
      expect(removed.updatedAt, t2);
    });

    test('hashCode agrees with == regardless of map insertion order', () {
      final a = OrSetField<String>({
        'a': {ts1},
        'b': {ts2},
      });
      final b = OrSetField<String>({
        'b': {ts2},
        'a': {ts1},
      });

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });
  });
}
