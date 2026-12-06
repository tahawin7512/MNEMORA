import 'dart:io';

import '../../../domain/models/reader_file.dart';
import '../../../domain/services/reader_engine.dart';
import '../../../domain/services/reader_session.dart';
import 'pdf_reader_session.dart';

class PdfReaderEngine implements ReaderEngine {
  @override
  String get id => 'pdf';

  @override
  Set<String> get supportedExtensions => const {
        'pdf',
      };

  @override
  Future<ReaderSession> open(ReaderFile file) async {
    if (!supportedExtensions.contains(file.extension)) {
      throw FormatException(
        'PDF engine cannot open .${file.extension} files.',
      );
    }

    if (!file.hasValidPath) {
      throw ArgumentError(
        'PDF file path cannot be empty.',
      );
    }

    final pdfFile = File(file.path);

    if (!await pdfFile.exists()) {
      throw FileSystemException(
        'PDF file does not exist.',
        file.path,
      );
    }

    final actualSize = await pdfFile.length();

    if (actualSize == 0) {
      throw FormatException(
        'PDF file is empty.',
      );
    }

    return PdfReaderSession(
      filePath: file.path,
      initialPageNumber: file.initialPageNumber,
    );
  }
}
