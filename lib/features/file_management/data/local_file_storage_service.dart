import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../core/utils/file_extensions.dart';
import '../domain/models/selected_file.dart';
import '../domain/models/stored_file.dart';
import '../domain/services/file_storage_service.dart';

class LocalFileStorageService implements FileStorageService {
  static const String _libraryFolderName = 'library';

  Future<Directory> _getLibraryDirectory() async {
    final appDirectory = await getApplicationDocumentsDirectory();

    final libraryDirectory = Directory(
      p.join(
        appDirectory.path,
        _libraryFolderName,
      ),
    );

    if (!await libraryDirectory.exists()) {
      await libraryDirectory.create(
        recursive: true,
      );
    }

    return libraryDirectory;
  }

  String _sanitizeFileName(String fileName) {
    final sanitized = fileName
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'[\x00-\x1F]'), '')
        .trim();

    if (sanitized.isEmpty || sanitized == '.' || sanitized == '..') {
      return 'imported_file';
    }

    return sanitized;
  }

  Future<File> _findAvailableDestination(
    Directory directory,
    String fileName,
  ) async {
    final safeName = _sanitizeFileName(fileName);

    final extension = p.extension(safeName);
    final baseName = p.basenameWithoutExtension(safeName);

    var candidate = File(
      p.join(directory.path, safeName),
    );

    var counter = 1;

    while (await candidate.exists()) {
      final newName = '$baseName ($counter)$extension';

      candidate = File(
        p.join(directory.path, newName),
      );

      counter++;
    }

    return candidate;
  }

  @override
  Future<StoredFile> importFile(
    SelectedFile selectedFile,
  ) async {
    final extension = selectedFile.extension
        .toLowerCase()
        .replaceFirst('.', '');

    if (!FileExtensions.isSupported(extension)) {
      throw UnsupportedError(
        'This file format is not supported.',
      );
    }

    final source = File(selectedFile.path);

    if (!await source.exists()) {
      throw FileSystemException(
        'The selected source file does not exist.',
        selectedFile.path,
      );
    }

    final directory = await _getLibraryDirectory();

    final absoluteSourcePath = p.normalize(
      p.absolute(source.path),
    );

    final absoluteLibraryPath = p.normalize(
      p.absolute(directory.path),
    );

    if (p.isWithin(
      absoluteLibraryPath,
      absoluteSourcePath,
    )) {
      final stat = await source.stat();

      return StoredFile(
        name: p.basename(source.path),
        path: source.path,
        extension: extension,
        size: stat.size,
        importedAt: stat.modified,
      );
    }

    final destination = await _findAvailableDestination(
      directory,
      selectedFile.name,
    );

    final copiedFile = await source.copy(
      destination.path,
    );

    final stat = await copiedFile.stat();

    return StoredFile(
      name: p.basename(copiedFile.path),
      path: copiedFile.path,
      extension: extension,
      size: stat.size,
      importedAt: DateTime.now(),
    );
  }

  @override
  Future<void> deleteFile(
    StoredFile file,
  ) async {
    final directory = await _getLibraryDirectory();

    final libraryPath = p.normalize(
      p.absolute(directory.path),
    );

    final targetPath = p.normalize(
      p.absolute(file.path),
    );

    if (!p.isWithin(libraryPath, targetPath)) {
      throw ArgumentError(
        'The file does not belong to the MNEMORA library.',
      );
    }

    final target = File(targetPath);

    if (await target.exists()) {
      await target.delete();
    }
  }

  @override
  Future<bool> fileExists(
    StoredFile file,
  ) async {
    final directory = await _getLibraryDirectory();

    final libraryPath = p.normalize(
      p.absolute(directory.path),
    );

    final targetPath = p.normalize(
      p.absolute(file.path),
    );

    if (!p.isWithin(libraryPath, targetPath)) {
      return false;
    }

    return File(targetPath).exists();
  }
}
