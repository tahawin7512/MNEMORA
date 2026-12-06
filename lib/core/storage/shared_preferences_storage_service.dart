import 'package:shared_preferences/shared_preferences.dart';

import 'storage_service.dart';

class SharedPreferencesStorageService
    implements StorageService {
  SharedPreferences? _preferences;

  @override
  Future<void> initialize() async {
    _preferences = await SharedPreferences.getInstance();
  }

  SharedPreferences get _instance {
    final instance = _preferences;

    if (instance == null) {
      throw StateError(
        'StorageService has not been initialized.',
      );
    }

    return instance;
  }

  @override
  Future<String?> getString(String key) async {
    return _instance.getString(key);
  }

  @override
  Future<void> setString(
    String key,
    String value,
  ) async {
    await _instance.setString(key, value);
  }

  @override
  Future<bool?> getBool(String key) async {
    return _instance.getBool(key);
  }

  @override
  Future<void> setBool(
    String key,
    bool value,
  ) async {
    await _instance.setBool(key, value);
  }

  @override
  Future<int?> getInt(String key) async {
    return _instance.getInt(key);
  }

  @override
  Future<void> setInt(
    String key,
    int value,
  ) async {
    await _instance.setInt(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _instance.remove(key);
  }

  @override
  Future<void> clear() async {
    await _instance.clear();
  }
}
