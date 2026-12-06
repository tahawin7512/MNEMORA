import 'dart:io';

import '../../../domain/models/reader_file.dart';
import '../../../domain/services/reader_engine.dart';
import '../../../domain/services/reader_session.dart';
import 'html_reader_session.dart';

class HtmlReaderEngine implements ReaderEngine {
  static const Set<String> _extensions = {
    'html',
    'htm',
    'mhtml',
    'mht',
  };

  @override
  String get id => 'html';

  @override
  Set<String> get supportedExtensions => _extensions;

  @override
  Future<ReaderSession> open(ReaderFile file) async {
    if (!_extensions.contains(file.extension)) {
      throw FormatException(
        'Unsupported HTML format: ${file.extension}',
      );
    }

    if (!file.hasValidPath) {
      throw ArgumentError(
        'HTML file path is empty.',
      );
    }

    final htmlFile = File(file.path);

    if (!await htmlFile.exists()) {
      throw FileSystemException(
        'HTML file does not exist.',
        file.path,
      );
    }

    final fileSize = await htmlFile.length();

    if (fileSize <= 0) {
      throw FormatException(
        'HTML file is empty.',
      );
    }

    return HtmlReaderSession(
      filePath: htmlFile.path,
      extension: file.extension,
    );
  }
}
