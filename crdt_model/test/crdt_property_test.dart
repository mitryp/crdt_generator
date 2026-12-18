import 'package:crdt_model/crdt_model.dart';
import 'package:glados/glados.dart';

extension on Any {
  Generator<HlcTimestamp> get hlcTimestamp => any.combine3(
    any.intInRange(0, 1 << 50),
    any.intInRange(0, 1000),
    any.choose(['a', 'b', 'c', 'd', 'e']),
    (time, counter, nodeId) => HlcTimestamp(time, counter, nodeId),
  );

  Generator<LwwField<int>> get lwwFieldInt => any.combine2(
    any.int,
    any.hlcTimestamp,
    (value, ts) => LwwField(value, ts),
  );

  Generator<PnCounterField> get pnCounterField {
    final nodeIds = ['a', 'b', 'c'];
    return any.combine2(any.intInRange(0, 100), any.intInRange(0, 100), (
      inc,
      dec,
    ) {
      final rng = Random(inc ^ dec);
      var field = const PnCounterField();
      for (var i = 0; i < inc % 10; i++) {
        field = field.increment(nodeIds[rng.nextInt(3)], rng.nextInt(10) + 1);
      }
      for (var i = 0; i < dec % 5; i++) {
        field = field.decrement(nodeIds[rng.nextInt(3)], rng.nextInt(5) + 1);
      }
      return field;
    });
  }

  Generator<OrSetField<String>> get orSetFieldString {
    return any.combine2(any.intInRange(0, 50), any.hlcTimestamp, (
      seed,
      baseTs,
    ) {
      final rng = Random(seed);
      final items = ['x', 'y', 'z', 'w', 'v'];
      var field = const OrSetField<String>();
      for (var i = 0; i < seed % 5 + 1; i++) {
        final item = items[rng.nextInt(items.length)];
        final ts = HlcTimestamp(
          baseTs.logicalTimeUs + i * 100,
          i,
          baseTs.nodeId,
        );
        field = field.add(item, ts);
      }
      return field;
    });
  }
}

void main() {
  group('LwwField property tests', () {
    Glados2(any.lwwFieldInt, any.lwwFieldInt).test(
      'commutativity: a.merge(b) == b.merge(a)',
      (a, b) {
        expect(a.merge(b), equals(b.merge(a)));
      },
    );

    Glados(any.lwwFieldInt).test('idempotency: a.merge(a) == a', (a) {
      expect(a.merge(a), equals(a));
    });

    Glados3(any.lwwFieldInt, any.lwwFieldInt, any.lwwFieldInt).test(
      'associativity: a.merge(b).merge(c) == a.merge(b.merge(c))',
      (a, b, c) {
        expect(a.merge(b).merge(c), equals(a.merge(b.merge(c))));
      },
    );
  });

  group('PnCounterField property tests', () {
    Glados2(any.pnCounterField, any.pnCounterField).test('commutativity', (
      a,
      b,
    ) {
      expect(a.merge(b), equals(b.merge(a)));
    });

    Glados(any.pnCounterField).test('idempotency', (a) {
      expect(a.merge(a), equals(a));
    });

    Glados3(any.pnCounterField, any.pnCounterField, any.pnCounterField).test(
      'associativity',
      (a, b, c) {
        expect(a.merge(b).merge(c), equals(a.merge(b.merge(c))));
      },
    );
  });

  group('OrSetField property tests', () {
    Glados2(any.orSetFieldString, any.orSetFieldString).test('commutativity', (
      a,
      b,
    ) {
      expect(a.merge(b), equals(b.merge(a)));
    });

    Glados(any.orSetFieldString).test('idempotency', (a) {
      expect(a.merge(a), equals(a));
    });

    Glados3(
      any.orSetFieldString,
      any.orSetFieldString,
      any.orSetFieldString,
    ).test('associativity', (a, b, c) {
      expect(a.merge(b).merge(c), equals(a.merge(b.merge(c))));
    });

    Glados(any.orSetFieldString).test(
      'remove-then-merge with a stale replica never resurrects',
      (a) {
        for (final item in a.value) {
          final stale = a;
          final removed = a.remove(item);
          final merged = removed.merge(stale);
          expect(merged.value, isNot(contains(item)));
        }
      },
    );

    Glados2(any.orSetFieldString, any.intInRange(1, 1 << 40)).test(
      'concurrent add wins over remove of the same element',
      (a, offset) {
        const token1 = HlcTimestamp(100, 0, 'a');
        final concurrentToken = HlcTimestamp(100 + offset, 0, 'a');
        const item = 'concurrent-item';

        final withItem = a.add(item, token1);
        final removedElsewhere = withItem.remove(item);
        // Unseen by the remover: a new token for the same element.
        final concurrentAdd = withItem.add(item, concurrentToken);

        final merged = removedElsewhere.merge(concurrentAdd);
        expect(merged.value, contains(item));
      },
    );
  });

  group('HLC monotonicity', () {
    test('sequential send() always increases', () {
      var time = 1000;
      final hlc = Hlc('test', nowUs: () => time);

      HlcTimestamp? prev;
      for (var i = 0; i < 100; i++) {
        final ts = hlc.send();
        if (prev != null) {
          expect(ts > prev, isTrue, reason: '$ts should be > $prev');
        }
        prev = ts;
        if (i % 7 == 0) time += 100; // occasional physical advance
      }
    });

    test('receive then send always increases', () {
      var time = 1000;
      final hlc = Hlc('a', nowUs: () => time);

      final ts1 = hlc.send();
      final remote = HlcTimestamp(5000, 10, 'b');
      final ts2 = hlc.receive(remote);
      final ts3 = hlc.send();

      expect(ts2 > ts1, isTrue);
      expect(ts3 > ts2, isTrue);
    });
  });
}
