import 'dart:io';

import '../../../domain/models/reader_file.dart';
import '../../../domain/services/reader_engine.dart';
import '../../../domain/services/reader_session.dart';
import 'image_reader_session.dart';

class ImageReaderEngine implements ReaderEngine {
  static const Set<String> _extensions = {
    'jpg',
    'jpeg',
    'png',
    'gif',
    'bmp',
    'webp',
  };

  @override
  String get id => 'image';

  @override
  Set<String> get supportedExtensions => _extensions;

  @override
  Future<ReaderSession> open(ReaderFile file) async {
    if (!supportedExtensions.contains(file.extension)) {
      throw FormatException(
        'Image engine cannot open .${file.extension} files.',
      );
    }

    if (!file.hasValidPath) {
      throw ArgumentError(
        'Image file path cannot be empty.',
      );
    }

    final imageFile = File(file.path);

    if (!await imageFile.exists()) {
      throw FileSystemException(
        'Image file does not exist.',
        file.path,
      );
    }

    final fileSize = await imageFile.length();

    if (fileSize == 0) {
      throw FormatException(
        'Image file is empty.',
      );
    }

    return ImageReaderSession(
      filePath: file.path,
    );
  }
}
