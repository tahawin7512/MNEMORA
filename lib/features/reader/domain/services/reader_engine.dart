import '../models/reader_file.dart';
import 'reader_session.dart';

abstract interface class ReaderEngine {
  String get id;

  Set<String> get supportedExtensions;

  Future<ReaderSession> open(ReaderFile file);
}
