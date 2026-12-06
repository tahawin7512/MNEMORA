import 'shared_preferences_storage_service.dart';
import 'storage_service.dart';

abstract final class StorageFactory {
  static Future<StorageService> create() async {
    final storage = SharedPreferencesStorageService();

    await storage.initialize();

    return storage;
  }
}
