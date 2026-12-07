import '../models/selected_file.dart';
import '../models/stored_file.dart';
import '../services/file_selection_service.dart';
import '../services/file_storage_service.dart';
import '../services/library_service.dart';

class ImportSelectedFileUseCase {
  final FileSelectionService _fileSelectionService;
  final FileStorageService _fileStorageService;
  final LibraryService _libraryService;

  const ImportSelectedFileUseCase({
    required FileSelectionService fileSelectionService,
    required FileStorageService fileStorageService,
    required LibraryService libraryService,
  })  : _fileSelectionService = fileSelectionService,
        _fileStorageService = fileStorageService,
        _libraryService = libraryService;

  Future<StoredFile?> execute() async {
    final SelectedFile? selectedFile =
        await _fileSelectionService.pickSupportedFile();

    if (selectedFile == null) {
      return null;
    }

    return executeSelectedFile(selectedFile);
  }

  Future<StoredFile> executeSelectedFile(
    SelectedFile selectedFile,
  ) async {
    final storedFile = await _fileStorageService.importFile(
      selectedFile,
    );

    await _libraryService.addItem(storedFile);

    return storedFile;
  }
}
