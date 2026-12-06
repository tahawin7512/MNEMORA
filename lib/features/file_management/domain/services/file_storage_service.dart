import '../models/selected_file.dart';
import '../models/stored_file.dart';

abstract interface class FileStorageService {
  Future<StoredFile> importFile(
    SelectedFile file,
  );

  Future<void> deleteFile(
    StoredFile file,
  );

  Future<bool> fileExists(
    StoredFile file,
  );
}
