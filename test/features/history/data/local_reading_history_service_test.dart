import 'package:flutter_test/flutter_test.dart';

import 'package:mnemora/core/storage/storage_service.dart';
import 'package:mnemora/core/storage/storage_keys.dart';
import 'package:mnemora/features/history/data/local_reading_history_service.dart';
import 'package:mnemora/features/history/domain/models/reading_history_entry.dart';

class FakeStorageService implements StorageService {
  final Map<String, Object> values = {};

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> getString(String key) async {
    return values[key] as String?;
  }

  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<bool?> getBool(String key) async {
    return values[key] as bool?;
  }

  @override
  Future<void> setBool(String key, bool value) async {
    values[key] = value;
  }

  @override
  Future<int?> getInt(String key) async {
    return values[key] as int?;
  }

  @override
  Future<void> setInt(String key, int value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }

  @override
  Future<void> clear() async {
    values.clear();
  }
}

void main() {
  group('LocalReadingHistoryService', () {
    late FakeStorageService storage;
    late LocalReadingHistoryService service;

    setUp(() {
      storage = FakeStorageService();
      service = LocalReadingHistoryService(storage);
    });

    ReadingHistoryEntry createEntry({
      required String path,
      required String name,
      int currentPage = 0,
      int totalPages = 0,
      DateTime? lastOpenedAt,
    }) {
      return ReadingHistoryEntry(
        path: path,
        name: name,
        extension: 'pdf',
        fileSize: 1024,
        currentPage: currentPage,
        totalPages: totalPages,
        lastOpenedAt:
            lastOpenedAt ?? DateTime.utc(2026, 12, 1),
      );
    }

    test('returns empty list when history does not exist', () async {
      final history = await service.getHistory();

      expect(history, isEmpty);
    });

    test('adds a new history entry', () async {
      await service.addOrUpdate(
        createEntry(
          path: '/books/one.pdf',
          name: 'Book One',
        ),
      );

      final history = await service.getHistory();

      expect(history.length, 1);
      expect(history.first.name, 'Book One');
      expect(history.first.path, '/books/one.pdf');
    });

    test('updates existing entry instead of creating duplicate', () async {
      await service.addOrUpdate(
        createEntry(
          path: '/books/one.pdf',
          name: 'Old Name',
        ),
      );

      await service.addOrUpdate(
        createEntry(
          path: '/books/one.pdf',
          name: 'Updated Name',
          currentPage: 12,
          totalPages: 100,
        ),
      );

      final history = await service.getHistory();

      expect(history.length, 1);
      expect(history.first.name, 'Updated Name');
      expect(history.first.currentPage, 12);
    });

    test('updates reading progress without changing last opened time', () async {
      final openedAt = DateTime.utc(2026, 12, 2, 10);

      await service.addOrUpdate(
        createEntry(
          path: '/books/one.pdf',
          name: 'Book One',
          totalPages: 100,
          lastOpenedAt: openedAt,
        ),
      );

      await service.updateProgress(
        path: '/books/one.pdf',
        currentPage: 45,
        totalPages: 100,
      );

      final history = await service.getHistory();

      expect(history.first.currentPage, 45);
      expect(history.first.totalPages, 100);
      expect(history.first.progress, 0.45);
      expect(history.first.lastOpenedAt, isNot(openedAt));
    });

    test('progress updates do not move an older file above a newer file', () async {
      final olderDate = DateTime.utc(2026, 12, 1);
      final newerDate = DateTime.utc(2026, 12, 3);

      await service.addOrUpdate(
        createEntry(
          path: '/books/old.pdf',
          name: 'Older Book',
          lastOpenedAt: olderDate,
        ),
      );

      await service.addOrUpdate(
        createEntry(
          path: '/books/new.pdf',
          name: 'Newer Book',
          lastOpenedAt: newerDate,
        ),
      );

      await service.updateProgress(
        path: '/books/old.pdf',
        currentPage: 30,
        totalPages: 100,
      );

      final history = await service.getHistory();

      expect(history.length, 2);
      expect(history.first.path, '/books/new.pdf');
      expect(history.last.path, '/books/old.pdf');
    });

    test('does nothing when updating an unknown file', () async {
      await service.updateProgress(
        path: '/books/missing.pdf',
        currentPage: 10,
        totalPages: 20,
      );

      final history = await service.getHistory();

      expect(history, isEmpty);
    });

    test('removes selected history entry', () async {
      await service.addOrUpdate(
        createEntry(
          path: '/books/one.pdf',
          name: 'Book One',
        ),
      );

      await service.addOrUpdate(
        createEntry(
          path: '/books/two.pdf',
          name: 'Book Two',
        ),
      );

      await service.remove('/books/one.pdf');

      final history = await service.getHistory();

      expect(history.length, 1);
      expect(history.first.path, '/books/two.pdf');
    });

    test('clears all history', () async {
      await service.addOrUpdate(
        createEntry(
          path: '/books/one.pdf',
          name: 'Book One',
        ),
      );

      await service.clear();

      final history = await service.getHistory();

      expect(history, isEmpty);
      expect(
        storage.values.containsKey(StorageKeys.readingHistory),
        false,
      );
    });

    test('handles invalid stored JSON safely', () async {
      await storage.setString(
        StorageKeys.readingHistory,
        'invalid json',
      );

      final history = await service.getHistory();

      expect(history, isEmpty);
    });

    test('ignores invalid entries inside stored history', () async {
      await storage.setString(
        StorageKeys.readingHistory,
        '[{"invalid": true}]',
      );

      final history = await service.getHistory();

      expect(history, isEmpty);
    });
  });
}
