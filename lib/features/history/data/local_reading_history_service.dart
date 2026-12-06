import 'dart:convert';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/storage/storage_keys.dart';
import '../../../../core/storage/storage_service.dart';

import '../domain/models/reading_history_entry.dart';
import '../domain/services/reading_history_service.dart';

class LocalReadingHistoryService
    implements ReadingHistoryService {
  final StorageService _storage;

  LocalReadingHistoryService(this._storage);

  @override
  Future<List<ReadingHistoryEntry>> getHistory() async {
    final raw = await _storage.getString(
      StorageKeys.readingHistory,
    );

    if (raw == null || raw.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) {
        return [];
      }

      final entries = <ReadingHistoryEntry>[];

      for (final item in decoded) {
        if (item is! Map) continue;

        try {
          final json = Map<String, dynamic>.from(item);

          entries.add(
            ReadingHistoryEntry.fromJson(json),
          );
        } catch (_) {
          continue;
        }
      }

      entries.sort(
        (a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt),
      );

      return entries;
    } catch (_) {
      return [];
    }
  }

  Future<void> _save(
    List<ReadingHistoryEntry> entries,
  ) async {
    entries.sort(
      (a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt),
    );

    final limitedEntries = entries
        .take(AppConstants.maxRecentFiles)
        .toList();

    final encoded = jsonEncode(
      limitedEntries.map((entry) => entry.toJson()).toList(),
    );

    await _storage.setString(
      StorageKeys.readingHistory,
      encoded,
    );
  }

  @override
  Future<void> addOrUpdate(
    ReadingHistoryEntry entry,
  ) async {
    final entries = await getHistory();

    entries.removeWhere(
      (item) => item.path == entry.path,
    );

    entries.insert(
      0,
      entry.copyWith(
        lastOpenedAt: DateTime.now(),
      ),
    );

    await _save(entries);
  }

  @override
  Future<void> updateProgress({
    required String path,
    required int currentPage,
    required int totalPages,
  }) async {
    final entries = await getHistory();

    final index = entries.indexWhere(
      (entry) => entry.path == path,
    );

    if (index == -1) return;

    entries[index] = entries[index].copyWith(
      currentPage: currentPage,
      totalPages: totalPages,
      lastOpenedAt: DateTime.now(),
    );

    await _save(entries);
  }

  @override
  Future<void> remove(String path) async {
    final entries = await getHistory();

    entries.removeWhere(
      (entry) => entry.path == path,
    );

    await _save(entries);
  }

  @override
  Future<void> clear() async {
    await _storage.remove(
      StorageKeys.readingHistory,
    );
  }
}
