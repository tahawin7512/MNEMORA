import 'dart:async';
import 'dart:convert';

import '../../../core/constants/app_constants.dart';
import '../../../core/storage/storage_keys.dart';
import '../../../core/storage/storage_service.dart';

import '../domain/models/reading_history_entry.dart';
import '../domain/services/reading_history_service.dart';

class LocalReadingHistoryService
    implements ReadingHistoryService {
  final StorageService _storage;

  Future<void> _operationQueue = Future<void>.value();

  LocalReadingHistoryService(this._storage);

  Future<T> _runExclusive<T>(
    Future<T> Function() operation,
  ) {
    final completer = Completer<T>();

    _operationQueue = _operationQueue.then((_) async {
      try {
        final result = await operation();
        completer.complete(result);
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });

    return completer.future;
  }

  @override
  Future<List<ReadingHistoryEntry>> getHistory() {
    return _runExclusive(_readHistory);
  }

  Future<List<ReadingHistoryEntry>> _readHistory() async {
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

      _sortByLastOpened(entries);

      return entries;
    } catch (_) {
      return [];
    }
  }

  void _sortByLastOpened(
    List<ReadingHistoryEntry> entries,
  ) {
    entries.sort(
      (a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt),
    );
  }

  Future<void> _save(
    List<ReadingHistoryEntry> entries,
  ) async {
    _sortByLastOpened(entries);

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
  ) {
    return _runExclusive(() async {
      final entries = await _readHistory();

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
    });
  }

  @override
  Future<void> updateProgress({
    required String path,
    required int currentPage,
    required int totalPages,
  }) {
    return _runExclusive(() async {
      final entries = await _readHistory();

      final index = entries.indexWhere(
        (entry) => entry.path == path,
      );

      if (index == -1) return;

      entries[index] = entries[index].copyWith(
        currentPage: currentPage,
        totalPages: totalPages,
      );

      // Progress updates must not change lastOpenedAt.
      await _save(entries);
    });
  }

  @override
  Future<void> remove(String path) {
    return _runExclusive(() async {
      final entries = await _readHistory();

      entries.removeWhere(
        (entry) => entry.path == path,
      );

      await _save(entries);
    });
  }

  @override
  Future<void> clear() {
    return _runExclusive(() async {
      await _storage.remove(
        StorageKeys.readingHistory,
      );
    });
  }
}
