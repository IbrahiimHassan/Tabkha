import 'package:hive/hive.dart';

abstract class CartStorage {
  Future<Map<String, dynamic>?> read(String customerId);
  Future<void> write(String customerId, Map<String, dynamic> value);
}

class HiveCartStorage implements CartStorage {
  HiveCartStorage(this.box);
  final Box<dynamic> box;

  @override
  Future<Map<String, dynamic>?> read(String customerId) async {
    final value = box.get(customerId);
    return value == null ? null : Map<String, dynamic>.from(value as Map);
  }

  @override
  Future<void> write(String customerId, Map<String, dynamic> value) =>
      box.put(customerId, value);
}

class MemoryCartStorage implements CartStorage {
  final _values = <String, Map<String, dynamic>>{};

  @override
  Future<Map<String, dynamic>?> read(String customerId) async =>
      _values[customerId];

  @override
  Future<void> write(String customerId, Map<String, dynamic> value) async {
    _values[customerId] = value;
  }
}
