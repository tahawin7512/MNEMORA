import 'package:flutter_test/flutter_test.dart';

import 'package:mnemora/features/history/domain/models/reading_history_entry.dart';

void main() {
  group('ReadingHistoryEntry', () {
    final openedAt = DateTime.utc(2026, 12, 6, 12);

    ReadingHistoryEntry createEntry({
      int currentPage = 5,
      int totalPages = 10,
    }) {
      return ReadingHistoryEntry(
        path: '/books/example.pdf',
        name: 'Example',
        extension: 'pdf',
        fileSize: 1024,
        currentPage: currentPage,
        totalPages: totalPages,
        lastOpenedAt: openedAt,
      );
    }

    test('calculates reading progress correctly', () {
      final entry = createEntry();

      expect(entry.progress, 0.5);
    });

    test('returns zero when total pages is zero', () {
      final entry = createEntry(
        currentPage: 0,
        totalPages: 0,
      );

      expect(entry.progress, 0.0);
    });

    test('does not exceed maximum progress', () {
      final entry = createEntry(
        currentPage: 15,
        totalPages: 10,
      );

      expect(entry.progress, 1.0);
    });

    test('does not return negative progress', () {
      final entry = createEntry(
        currentPage: -5,
        totalPages: 10,
      );

      expect(entry.progress, 0.0);
    });

    test('copyWith changes selected fields only', () {
      final original = createEntry();

      final updated = original.copyWith(
        currentPage: 8,
        totalPages: 20,
      );

      expect(updated.currentPage, 8);
      expect(updated.totalPages, 20);
      expect(updated.name, original.name);
      expect(updated.path, original.path);
      expect(updated.fileSize, original.fileSize);
    });

    test('converts entry to JSON and back', () {
      final original = createEntry();

      final json = original.toJson();

      final restored = ReadingHistoryEntry.fromJson(json);

      expect(restored.path, original.path);
      expect(restored.name, original.name);
      expect(restored.extension, original.extension);
      expect(restored.fileSize, original.fileSize);
      expect(restored.currentPage, original.currentPage);
      expect(restored.totalPages, original.totalPages);
      expect(restored.lastOpenedAt, original.lastOpenedAt);
    });
  });
}
