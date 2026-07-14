import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

void main() {
  group('Hlc', () {
    test('send() advances logical time to physical clock', () {
      var time = 1000;
      final hlc = Hlc('node-a', nowUs: () => time);

      final ts1 = hlc.send();
      expect(ts1.logicalTimeUs, 1000);
      expect(ts1.counter, 0);
      expect(ts1.nodeId, 'node-a');

      time = 2000;
      final ts2 = hlc.send();
      expect(ts2.logicalTimeUs, 2000);
      expect(ts2.counter, 0);
    });

    test('send() increments counter when physical clock unchanged', () {
      final hlc = Hlc('node-a', nowUs: () => 1000);

      final ts1 = hlc.send();
      final ts2 = hlc.send();
      final ts3 = hlc.send();

      expect(ts1.counter, 0);
      expect(ts2.counter, 1);
      expect(ts3.counter, 2);
      expect(ts2.logicalTimeUs, 1000);
    });

    test('send() monotonicity: each timestamp > previous', () {
      var time = 1000;
      final hlc = Hlc('node-a', nowUs: () => time);

      final timestamps = <HlcTimestamp>[];
      for (var i = 0; i < 10; i++) {
        timestamps.add(hlc.send());
        if (i % 3 == 0) time += 100;
      }

      for (var i = 1; i < timestamps.length; i++) {
        expect(
          timestamps[i] > timestamps[i - 1],
          isTrue,
          reason: '${timestamps[i]} should be > ${timestamps[i - 1]}',
        );
      }
    });

    test('receive() advances past remote timestamp', () {
      final hlc = Hlc('node-a', nowUs: () => 1000);
      hlc.send(); // local at 1000:0

      final remote = HlcTimestamp(2000, 5, 'node-b');
      final ts = hlc.receive(remote);

      expect(ts.logicalTimeUs, 2000);
      expect(ts.counter, 6); // remote counter + 1
    });

    test('receive() uses physical clock when it leads', () {
      final hlc = Hlc('node-a', nowUs: () => 5000);

      final remote = HlcTimestamp(2000, 5, 'node-b');
      final ts = hlc.receive(remote);

      expect(ts.logicalTimeUs, 5000);
      expect(ts.counter, 0);
    });

    test('receive() handles same logical time', () {
      final hlc = Hlc('node-a', nowUs: () => 1000);
      hlc.send(); // local at 1000:0

      final remote = HlcTimestamp(1000, 3, 'node-b');
      final ts = hlc.receive(remote);

      expect(ts.logicalTimeUs, 1000);
      expect(ts.counter, 4); // max(0, 3) + 1
    });

    test('receive() when local is ahead', () {
      var time = 500;
      final hlc = Hlc('node-a', nowUs: () => time);

      // Advance local logical time ahead
      time = 3000;
      hlc.send(); // local at 3000:0

      time = 500; // physical clock goes back
      final remote = HlcTimestamp(1000, 0, 'node-b');
      final ts = hlc.receive(remote);

      expect(ts.logicalTimeUs, 3000);
      expect(ts.counter, 1);
    });

    test('now returns current state without advancing', () {
      final hlc = Hlc('node-a', nowUs: () => 1000);
      final ts1 = hlc.send();
      final now = hlc.now;
      expect(now, equals(ts1));
    });
  });
}
