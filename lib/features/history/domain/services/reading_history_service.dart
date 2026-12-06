import '../models/reading_history_entry.dart';

abstract interface class ReadingHistoryService {
  Future<List<ReadingHistoryEntry>> getHistory();

  Future<void> addOrUpdate(
    ReadingHistoryEntry entry,
  );

  Future<void> updateProgress({
    required String path,
    required int currentPage,
    required int totalPages,
  });

  Future<void> remove(String path);

  Future<void> clear();
}
