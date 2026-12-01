import 'dart:async';

/// Tiny in-memory keyed store with change streams, used by mock repositories.
class MemoryStore<T> {
  MemoryStore(Iterable<T> seed, this._idOf) {
    for (final e in seed) {
      _items[_idOf(e)] = e;
    }
  }

  final String Function(T) _idOf;
  final Map<String, T> _items = {};
  final _changes = StreamController<void>.broadcast();

  T? get(String id) => _items[id];
  List<T> all([bool Function(T)? where]) =>
      _items.values.where(where ?? (_) => true).toList();

  void put(T item) {
    _items[_idOf(item)] = item;
    _changes.add(null);
  }

  void remove(String id) {
    _items.remove(id);
    _changes.add(null);
  }

  Stream<List<T>> watchAll([bool Function(T)? where]) => _live(() => all(where));

  Stream<T?> watch(String id) => _live(() => get(id));

  /// Emits the current value on listen, then again after every change.
  /// Subscribes to changes synchronously so no update can be missed.
  Stream<R> _live<R>(R Function() read) {
    late StreamController<R> c;
    StreamSubscription<void>? sub;
    c = StreamController<R>(
      onListen: () {
        c.add(read());
        sub = _changes.stream.listen((_) => c.add(read()));
      },
      onCancel: () {
        sub?.cancel();
      },
    );
    return c.stream;
  }
}
