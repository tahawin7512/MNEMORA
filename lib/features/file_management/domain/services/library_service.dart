import '../models/stored_file.dart';

abstract interface class LibraryService {
  Future<List<StoredFile>> getItems();

  Future<void> addItem(StoredFile file);

  Future<void> removeItem(String path);

  Future<void> clearItems();
}
