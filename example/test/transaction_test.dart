import 'package:crdt_example/transaction.dart';
import 'package:crdt_model/crdt_model.dart';
import 'package:test/test.dart';

void main() {
  test('a record whose only mutation is an OrSet remove reports '
      'lastUpdatedAt at that removal, not the earlier add', () {
    var now = 1000;
    final ctx = CrdtContext(
      nodeId: 'node-a',
      clock: Hlc('node-a', nowUs: () => now),
    );

    var record = $CrdtTransactionFactory.create(
      ctx,
      id: 't1',
      amount: 10,
      category: 'food',
    );

    now = 2000;
    record = ctx.mutateTransaction(record, (m) => m.tags.add('Dave'));
    final afterAdd = record.lastUpdatedAt;

    now = 3000;
    record = ctx.mutateTransaction(record, (m) => m.tags.remove('Dave'));
    final afterRemove = record.lastUpdatedAt;

    expect(record.tags, isEmpty);
    expect(afterRemove, isNot(afterAdd));
    expect(afterRemove, record.tagsField.updatedAt);
  });

  test('removing one element of an addAll does not drop its siblings', () {
    var now = 1000;
    final ctx = CrdtContext(
      nodeId: 'node-a',
      clock: Hlc('node-a', nowUs: () => now),
    );

    var record = $CrdtTransactionFactory.create(
      ctx,
      id: 't1',
      amount: 10,
      category: 'food',
    );

    now = 2000;
    record = ctx.mutateTransaction(
      record,
      (m) => m.tags.addAll({'Dave', 'Erin'}),
    );

    now = 3000;
    record = ctx.mutateTransaction(record, (m) => m.tags.remove('Erin'));

    expect(record.tags, {'Dave'});
  });
}
