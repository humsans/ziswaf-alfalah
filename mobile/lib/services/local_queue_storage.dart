import 'package:hive/hive.dart';

/// Abstraksi penyimpanan antrean offline agar bisa diuji tanpa filesystem di `flutter test`.
abstract interface class OfflineQueueStore {
  List<String> readAll();
  Future<void> put(String key, String jsonValue);
  Future<void> delete(String key);
}

final class HiveOfflineQueueStore implements OfflineQueueStore {
  HiveOfflineQueueStore(this._box);

  final Box<String> _box;

  @override
  List<String> readAll() => _box.values.toList(growable: false);

  @override
  Future<void> put(String key, String jsonValue) => _box.put(key, jsonValue);

  @override
  Future<void> delete(String key) => _box.delete(key);
}
