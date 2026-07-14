/// Emits the `_PnCounterProxy` and `_OrSetProxy` helper classes
/// used by the mutator for operator overloading.
///
/// These should be emitted once per generated file.
String emitProxyHelpers() => r'''
class _PnCounterProxy {
  final PnCounterField Function() _get;
  final void Function(PnCounterField) _set;
  final String _nodeId;

  _PnCounterProxy(this._get, this._set, this._nodeId);

  int get value => _get().value;

  void operator +(int amount) {
    _set(_get().increment(_nodeId, amount));
  }

  void operator -(int amount) {
    _set(_get().decrement(_nodeId, amount));
  }

  void increment([int amount = 1]) {
    _set(_get().increment(_nodeId, amount));
  }

  void decrement([int amount = 1]) {
    _set(_get().decrement(_nodeId, amount));
  }
}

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
    _set(_get().remove(element));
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
