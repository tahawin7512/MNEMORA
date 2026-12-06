import '../models/reader_settings.dart';

abstract interface class ReaderSettingsService {
  Future<ReaderSettings> load();

  Future<void> save(ReaderSettings settings);

  Future<void> reset();
}
