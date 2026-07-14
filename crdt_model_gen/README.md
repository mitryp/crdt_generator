# crdt_model_gen

Code generator for [`crdt_model`](../crdt_model/). Produces `.crdt.dart` part files from
`@crdtModel`-annotated classes via `build_runner`.

## Setup

```yaml
# pubspec.yaml
dependencies:
  crdt_model: ^0.1.0

dev_dependencies:
  build_runner: ^2.4.0
  crdt_model_gen: ^0.1.0
```

```bash
dart run build_runner build
```

## What gets generated

For each `@crdtModel` class `Foo`, the generator produces:

- **`$CrdtFoo`** — immutable wrapper implementing `CrdtRecord` with:
  - Field accessors delegating to underlying CRDT fields
  - `merge()` for conflict-free merging
  - `toCbor()` / `fromCbor()` for binary serialization
  - `debugDump()` and `diff()` for inspection
  - `==`, `hashCode`, `toString()`
  - `dto` getter returning a plain `Foo` snapshot

- **`_$CrdtFooMutator`** — private proxy for ergonomic mutation with operator
  overloads for PnCounter (`+=` / `-=`) and OrSet (`add` / `remove`)

- **`$CrdtFooFactory.create()`** — factory for initial record creation

- **`$CrdtFooMutation` extension on `CrdtContext`** — `mutateFoo()` and
  `softDeleteFoo()` methods

See the [example project](../example/) for a complete working model.
