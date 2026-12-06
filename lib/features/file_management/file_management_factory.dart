import '../../core/storage/storage_service.dart';
import 'data/file_picker_service.dart';
import 'data/local_file_storage_service.dart';
import 'data/local_library_service.dart';
import 'domain/use_cases/import_selected_file_use_case.dart';
import 'presentation/controllers/file_management_controller.dart';

abstract final class FileManagementFactory {
  static FileManagementController create(
    StorageService storage,
  ) {
    final fileSelectionService = FilePickerService();

    final fileStorageService = LocalFileStorageService();

    final libraryService = LocalLibraryService(storage);

    final importUseCase = ImportSelectedFileUseCase(
      fileSelectionService: fileSelectionService,
      fileStorageService: fileStorageService,
      libraryService: libraryService,
    );

    return FileManagementController(
      importSelectedFileUseCase: importUseCase,
      libraryService: libraryService,
    );
  }
}
