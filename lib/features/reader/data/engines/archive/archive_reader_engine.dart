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

      // Sort archive pages naturally:
      // page1, page2, page10 instead of page1, page10, page2.
      imageEntries.sort(
        (a, b) => _compareNaturalNames(
          a.name,
          b.name,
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

/// Compares file names using natural numeric ordering.
int _compareNaturalNames(
  String first,
  String second,
) {
  final digitPattern = RegExp(r'\d+|\D+');

  final firstParts = digitPattern
      .allMatches(first)
      .map((match) => match.group(0)!)
      .toList();

  final secondParts = digitPattern
      .allMatches(second)
      .map((match) => match.group(0)!)
      .toList();

  final sharedLength = firstParts.length < secondParts.length
      ? firstParts.length
      : secondParts.length;

  for (var index = 0; index < sharedLength; index++) {
    final firstPart = firstParts[index];
    final secondPart = secondParts[index];

    final firstIsNumber =
        RegExp(r'^\d+$').hasMatch(firstPart);

    final secondIsNumber =
        RegExp(r'^\d+$').hasMatch(secondPart);

    int comparison;

    if (firstIsNumber && secondIsNumber) {
      comparison = _compareNumericParts(
        firstPart,
        secondPart,
      );
    } else {
      comparison = firstPart
          .toLowerCase()
          .compareTo(secondPart.toLowerCase());
    }

    if (comparison != 0) {
      return comparison;
    }
  }

  if (firstParts.length != secondParts.length) {
    return firstParts.length.compareTo(
      secondParts.length,
    );
  }

  // Keep the result deterministic when names differ only
  // by capitalization or leading zeroes.
  return first.compareTo(second);
}

/// Compares digit strings without converting them to int.
/// This avoids integer overflow for unusually large numbers.
int _compareNumericParts(
  String first,
  String second,
) {
  final normalizedFirst = _removeLeadingZeroes(first);
  final normalizedSecond = _removeLeadingZeroes(second);

  if (normalizedFirst.length != normalizedSecond.length) {
    return normalizedFirst.length.compareTo(
      normalizedSecond.length,
    );
  }

  return normalizedFirst.compareTo(normalizedSecond);
}

String _removeLeadingZeroes(String value) {
  var index = 0;

  while (index < value.length - 1 &&
      value.codeUnitAt(index) == 48) {
    index++;
  }

  return value.substring(index);
}
