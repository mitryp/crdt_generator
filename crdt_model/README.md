# crdt_model

Annotation-driven CRDT (Conflict-free Replicated Data Type) code generation for Dart.

`crdt_model` provides the runtime types, annotations, and CBOR codec used by the companion
code generator [`crdt_model_gen`](../crdt_model_gen/).

## Usage

### 1. Define your model

```dart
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
```

### 2. Run the generator

```bash
dart run build_runner build
```

This produces `transaction.crdt.dart` with a `$CrdtTransaction` wrapper class.

### 3. Create, mutate, merge

```dart
final ctx = CrdtContext(nodeId: 'node-a');

// Create a record
final txn = $CrdtTransactionFactory.create(ctx,
  id: 'txn-1',
  amount: 42.0,
  category: 'groceries',
);

// Mutate fields (single HLC tick)
final updated = ctx.mutateTransaction(txn, (m) {
  m.amount = 50.0;
  m.category = 'food';
  m.splitCount.increment();
  m.tags.add('shared');
});

// Merge with a remote copy
final merged = updated.merge(remoteTxn);

// Serialize / deserialize
final bytes = merged.toCbor();
final restored = $CrdtTransaction.fromCbor(bytes);
```

## Field types

| Annotation    | Dart type    | CRDT semantics                         |
|---------------|-------------|----------------------------------------|
| `@lww`        | any         | Last-Write-Wins register (highest HLC) |
| `@pnCounter`  | `int`       | PN-Counter (per-node increment/decrement) |
| `@orSet`      | `Set<T>`    | OR-Set with add-wins semantics         |
| `@crdtIgnore` | any         | Excluded from CRDT sync                |

## CRDT guarantees

All field types satisfy the CRDT algebraic laws:
- **Commutativity**: `a.merge(b) == b.merge(a)`
- **Associativity**: `a.merge(b).merge(c) == a.merge(b.merge(c))`
- **Idempotency**: `a.merge(a) == a`
