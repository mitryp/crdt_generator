## 0.1.0

- Initial release.
- HLC (Hybrid Logical Clock) implementation.
- CRDT field types: `LwwField<T>`, `PnCounterField`, `OrSetField<T>`.
- Annotations: `@crdtModel`, `@crdtId`, `@lww`, `@pnCounter`, `@orSet`, `@crdtIgnore`.
- `CrdtRecord` interface and `CrdtContext` for mutation.
- CBOR serialization with schema versioning and forward compatibility.
