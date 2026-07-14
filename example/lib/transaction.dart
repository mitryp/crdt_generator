import 'package:crdt_model/crdt_model.dart';

part 'transaction.crdt.dart';

@crdtModel
class Transaction {
  @crdtId
  final String id;

  @lww
  final double amount;

  @lww
  final String category;

  @pnCounter
  final int splitCount;

  @orSet
  final Set<String> tags;

  Transaction({
    required this.id,
    required this.amount,
    required this.category,
    required this.splitCount,
    required this.tags,
  });
}
