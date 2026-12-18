/// Emits the `_PnCounterProxy` helper class used by the mutator for
/// operator overloading. Emitted only when the model has a PnCounter field.
String emitPnCounterProxy() => r'''
class _PnCounterProxy {
  final PnCounterField Function() _get;
  final void Function(PnCounterField) _set;
  final HlcTimestamp _ts;

  _PnCounterProxy(this._get, this._set, this._ts);

  int get value => _get().value;

  void operator +(int amount) {
    _set(_get().increment(_ts.nodeId, amount, _ts));
  }

  void operator -(int amount) {
    _set(_get().decrement(_ts.nodeId, amount, _ts));
  }

  void increment([int amount = 1]) {
    _set(_get().increment(_ts.nodeId, amount, _ts));
  }

  void decrement([int amount = 1]) {
    _set(_get().decrement(_ts.nodeId, amount, _ts));
  }
}
''';

/// Emits the `_OrSetProxy` helper class used by the mutator for operator
/// overloading. Emitted only when the model has an OrSet field.
String emitOrSetProxy() => r'''
class _OrSetProxy<T> {
  final OrSetField<T> Function() _get;
  final void Function(OrSetField<T>) _set;
  final HlcTimestamp _ts;

  _OrSetProxy(this._get, this._set, this._ts);

  Set<T> get value => _get().value;

  void add(T element) {
    _set(_get().add(element, _ts));
  }

  void remove(T element) {
    _set(_get().remove(element, _ts));
  }

  void addAll(Iterable<T> elements) {
    var field = _get();
    for (final e in elements) {
      field = field.add(e, _ts);
    }
    _set(field);
  }
}
''';
