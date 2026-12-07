import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../../../core/utils/file_extensions.dart';
import '../../domain/models/selected_file.dart';
import '../../domain/models/stored_file.dart';
import '../../domain/services/library_service.dart';
import '../../domain/use_cases/import_selected_file_use_case.dart';

class FileManagementController extends ChangeNotifier {
  final ImportSelectedFileUseCase _importSelectedFileUseCase;
  final LibraryService _libraryService;

  List<StoredFile> _files = [];

  bool _isLoading = false;
  bool _isImporting = false;
  bool _isInitialized = false;

  String? _errorMessage;

  Future<void>? _initializationFuture;

  FileManagementController({
    required ImportSelectedFileUseCase importSelectedFileUseCase,
    required LibraryService libraryService,
  })  : _importSelectedFileUseCase = importSelectedFileUseCase,
        _libraryService = libraryService;

  List<StoredFile> get files => List.unmodifiable(_files);

  bool get isLoading => _isLoading;

  bool get isImporting => _isImporting;

  bool get isInitialized => _isInitialized;

  String? get errorMessage => _errorMessage;

  bool get isEmpty => _files.isEmpty;

  int get fileCount => _files.length;

  // --------------------------------------------------
  // INITIALIZATION
  // --------------------------------------------------

  Future<void> initialize() {
    if (_isInitialized) {
      return Future<void>.value();
    }

    return _initializationFuture ??=
        _performInitialization();
  }

  Future<void> _performInitialization() async {
    try {
      await loadLibrary();

      _isInitialized = true;
      notifyListeners();
    } finally {
      _initializationFuture = null;
    }
  }

  Future<void> loadLibrary() async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _files = await _libraryService.getItems();
    } catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --------------------------------------------------
  // IMPORT SELECTED FILE
  // --------------------------------------------------

  Future<StoredFile?> importSelectedFile() async {
    await initialize();

    if (_isImporting) {
      return null;
    }

    _isImporting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final importedFile =
          await _importSelectedFileUseCase.execute();

      if (importedFile != null) {
        _files = await _libraryService.getItems();
      }

      return importedFile;
    } catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _isImporting = false;
      notifyListeners();
    }
  }

  // --------------------------------------------------
  // IMPORT EXTERNAL FILE
  // --------------------------------------------------

  Future<StoredFile> importExternalFile(
    String filePath,
  ) async {
    await initialize();

    if (_isImporting) {
      throw StateError(
        'Another file import is already in progress.',
      );
    }

    _isImporting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final normalizedPath = filePath.trim();

      if (normalizedPath.isEmpty) {
        throw ArgumentError(
          'The shared file path is empty.',
        );
      }

      final sourceFile = File(normalizedPath);

      if (!await sourceFile.exists()) {
        throw FileSystemException(
          'The shared file could not be found.',
          normalizedPath,
        );
      }

      final fileName = p.basename(normalizedPath);

      final extension = p.extension(fileName)
          .replaceFirst('.', '')
          .toLowerCase();

      if (!FileExtensions.isSupported(extension)) {
        throw UnsupportedError(
          'MNEMORA does not support .$extension files.',
        );
      }

      final fileSize = await sourceFile.length();

      final selectedFile = SelectedFile(
        name: fileName,
        path: normalizedPath,
        extension: extension,
        size: fileSize,
      );

      final importedFile =
          await _importSelectedFileUseCase.executeSelectedFile(
        selectedFile,
      );

      _files = await _libraryService.getItems();

      return importedFile;
    } catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _isImporting = false;
      notifyListeners();
    }
  }

  // --------------------------------------------------
  // ERROR HANDLING
  // --------------------------------------------------

  void clearError() {
    if (_errorMessage == null) {
      return;
    }

    _errorMessage = null;
    notifyListeners();
  }
}
