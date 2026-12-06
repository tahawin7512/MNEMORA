import '../../core/storage/storage_service.dart';
import 'data/local_reading_history_service.dart';
import 'domain/services/reading_history_service.dart';
import 'presentation/controllers/reading_history_controller.dart';

abstract final class HistoryFactory {
  static ReadingHistoryController create(
    StorageService storage,
  ) {
    final ReadingHistoryService historyService =
        LocalReadingHistoryService(storage);

    return ReadingHistoryController(historyService);
  }
}
