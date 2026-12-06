import 'dart:async';
import 'dart:convert';

import '../../../../core/storage/storage_keys.dart';
import '../../../../core/storage/storage_service.dart';

import '../domain/models/stored_file.dart';
import '../domain/services/library_service.dart';

class LocalLibraryService implements LibraryService {
  final StorageService _storage;

  Future<void> _operationQueue = Future<void>.value();

  LocalLibraryService(this._storage);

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
  Future<List<StoredFile>> getItems() {
    return _runExclusive(_readItems);
  }

  Future<List<StoredFile>> _readItems() async {
    final raw = await _storage.getString(
      StorageKeys.libraryItems,
    );

    if (raw == null || raw.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) {
        return [];
      }

      final items = <StoredFile>[];

      for (final item in decoded) {
        if (item is! Map) continue;

        try {
          final json = Map<String, dynamic>.from(item);

          items.add(
            StoredFile.fromJson(json),
          );
        } catch (_) {
          continue;
        }
      }

      items.sort(
        (a, b) => b.importedAt.compareTo(a.importedAt),
      );

      return items;
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveItems(
    List<StoredFile> items,
  ) async {
    items.sort(
      (a, b) => b.importedAt.compareTo(a.importedAt),
    );

    final encoded = jsonEncode(
      items.map((item) => item.toJson()).toList(),
    );

    await _storage.setString(
      StorageKeys.libraryItems,
      encoded,
    );
  }

  @override
  Future<void> addItem(StoredFile file) {
    return _runExclusive(() async {
      final items = await _readItems();

      items.removeWhere(
        (item) => item.path == file.path,
      );

      items.insert(0, file);

      await _saveItems(items);
    });
  }

  @override
  Future<void> removeItem(String path) {
    return _runExclusive(() async {
      final items = await _readItems();

      items.removeWhere(
        (item) => item.path == path,
      );

      await _saveItems(items);
    });
  }

  @override
  Future<void> clearItems() {
    return _runExclusive(() async {
      await _storage.remove(
        StorageKeys.libraryItems,
      );
    });
  }
}
