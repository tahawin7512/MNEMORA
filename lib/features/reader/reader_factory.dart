import 'data/engines/archive/archive_reader_engine.dart';
import 'data/engines/html/html_reader_engine.dart';
import 'data/engines/image/image_reader_engine.dart';
import 'data/engines/pdf/pdf_reader_engine.dart';
import 'domain/services/reader_engine_registry.dart';

abstract final class ReaderFactory {
  static ReaderEngineRegistry createDefaultRegistry() {
    return ReaderEngineRegistry(
      engines: [
        PdfReaderEngine(),
        ImageReaderEngine(),
        ArchiveReaderEngine(),
        HtmlReaderEngine(),
      ],
    );
  }
}
