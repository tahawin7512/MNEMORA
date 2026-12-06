import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../domain/models/reader_file.dart';
import '../../../domain/services/reader_engine.dart';
import '../../../domain/services/reader_session.dart';
import 'archive_reader_session.dart';

class ArchiveReaderEngine implements ReaderEngine {
  static const Set<String> _extensions = {
    'cbz',
    'zip',
  };

  static const int _maxImageCount = 10000;
  static const int _maxSingleImageSize = 128 * 1024 * 1024;
  static const int _maxTotalImageSize = 1024 * 1024 * 1024;

  @override
  String get id => 'archive';

  @override
  Set<String> get supportedExtensions => _extensions;

  @override
  Future<ReaderSession> open(ReaderFile file) async {
    if (!_extensions.contains(file.extension)) {
      throw FormatException(
        'Unsupported archive format: ${file.extension}',
      );
    }

    if (!file.hasValidPath) {
      throw ArgumentError('Archive path is empty.');
    }

    final sourceFile = File(file.path);

    if (!await sourceFile.exists()) {
      throw FileSystemException(
        'Archive file does not exist.',
        file.path,
      );
    }

    final sourceSize = await sourceFile.length();

    if (sourceSize <= 0) {
      throw FormatException('Archive file is empty.');
    }

    final temporaryDirectory =
        await getTemporaryDirectory();

    final cacheDirectory =
        await temporaryDirectory.createTemp(
      'mnemora_archive_',
    );

    final inputStream = InputFileStream(file.path);

    final extractedImages = <File>[];

    var totalExtractedSize = 0;

    try {
      final archive = ZipDecoder().decodeStream(
        inputStream,
        verify: true,
      );

      final imageEntries = archive.files.where((entry) {
        if (!entry.isFile || entry.isSymbolicLink) {
          return false;
        }

        final extension = p
            .extension(entry.name)
            .replaceFirst('.', '')
            .toLowerCase();

        return const {
          'jpg',
          'jpeg',
          'png',
          'gif',
          'bmp',
          'webp',
        }.contains(extension);
      }).toList();

      imageEntries.sort(
        (a, b) => a.name.toLowerCase().compareTo(
              b.name.toLowerCase(),
            ),
      );

      if (imageEntries.isEmpty) {
        throw FormatException(
          'No supported images were found in this archive.',
        );
      }

      if (imageEntries.length > _maxImageCount) {
        throw FormatException(
          'The archive contains too many images.',
        );
      }

      for (var index = 0;
          index < imageEntries.length;
          index++) {
        final entry = imageEntries[index];

        if (entry.size <= 0) {
          continue;
        }

        if (entry.size > _maxSingleImageSize) {
          throw FormatException(
            'An image in the archive is too large.',
          );
        }

        totalExtractedSize += entry.size;

        if (totalExtractedSize > _maxTotalImageSize) {
          throw FormatException(
            'The total extracted image size is too large.',
          );
        }

        final originalName = p.basename(
          entry.name.replaceAll('\\', '/'),
        );

        final safeName = originalName.isEmpty
            ? 'image_$index'
            : originalName;

        final outputPath = p.join(
          cacheDirectory.path,
          '${index}_$safeName',
        );

        final outputStream = OutputFileStream(
          outputPath,
        );

        try {
          entry.writeContent(outputStream);
        } finally {
          outputStream.closeSync();
        }

        final outputFile = File(outputPath);

        if (await outputFile.exists() &&
            await outputFile.length() > 0) {
          extractedImages.add(outputFile);
        }
      }

      if (extractedImages.isEmpty) {
        throw FormatException(
          'No readable images were extracted.',
        );
      }

      return ArchiveReaderSession(
        images: extractedImages,
        cacheDirectory: cacheDirectory,
        initialPageNumber: file.initialPageNumber,
      );
    } catch (_) {
      if (await cacheDirectory.exists()) {
        await cacheDirectory.delete(
          recursive: true,
        );
      }

      rethrow;
    } finally {
      inputStream.closeSync();
    }
  }
}
