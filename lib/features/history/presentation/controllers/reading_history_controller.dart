import 'package:flutter/foundation.dart';

import '../../domain/models/reading_history_entry.dart';
import '../../domain/services/reading_history_service.dart';

class ReadingHistoryController extends ChangeNotifier {
  final ReadingHistoryService _historyService;

  List<ReadingHistoryEntry> _entries = [];

  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  Future<void>? _loadFuture;

  ReadingHistoryController(this._historyService);

  List<ReadingHistoryEntry> get entries =>
      List.unmodifiable(_entries);

  bool get isLoading => _isLoading;

  bool get isInitialized => _isInitialized;

  bool get isEmpty => _entries.isEmpty;

  int get entryCount => _entries.length;

  String? get errorMessage => _errorMessage;

  void _sortByLastOpened() {
    _entries.sort(
      (a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt),
    );
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    await loadHistory();
  }

  Future<void> loadHistory() {
    if (_isInitialized) {
      return Future<void>.value();
    }

    final existingFuture = _loadFuture;

    if (existingFuture != null) {
      return existingFuture;
    }

    final future = _performLoadHistory();
    _loadFuture = future;

    return future;
  }

  Future<void> _performLoadHistory() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _entries = await _historyService.getHistory();

      _sortByLastOpened();

      _isInitialized = true;
    } catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _isLoading = false;
      _loadFuture = null;
      notifyListeners();
    }
  }

  Future<void> recordOpened({
    required String path,
    required String name,
    required String extension,
    required int fileSize,
  }) async {
    if (!_isInitialized) {
      try {
        await initialize();
      } catch (_) {
        // History loading failure must not block reading.
      }
    }

    ReadingHistoryEntry? previousEntry;

    for (final entry in _entries) {
      if (entry.path == path) {
        previousEntry = entry;
        break;
      }
    }

    final newEntry = ReadingHistoryEntry(
      path: path,
      name: name,
      extension: extension,
      fileSize: fileSize,
      currentPage: previousEntry?.currentPage ?? 1,
      totalPages: previousEntry?.totalPages ?? 0,
      lastOpenedAt: DateTime.now(),
    );

    try {
      await _historyService.addOrUpdate(newEntry);

      _entries.removeWhere(
        (entry) => entry.path == path,
      );

      _entries.insert(0, newEntry);

      _sortByLastOpened();

      _errorMessage = null;

      notifyListeners();
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateProgress({
    required String path,
    required int currentPage,
    required int totalPages,
  }) async {
    if (currentPage < 1 || totalPages < 1) {
      return;
    }

    try {
      await _historyService.updateProgress(
        path: path,
        currentPage: currentPage,
        totalPages: totalPages,
      );

      final index = _entries.indexWhere(
        (entry) => entry.path == path,
      );

      if (index == -1) return;

      _entries[index] = _entries[index].copyWith(
        currentPage: currentPage,
        totalPages: totalPages,
      );

      // Keep the existing lastOpenedAt value.
      // Reading progress is not a new opening event.

      _errorMessage = null;

      notifyListeners();
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> removeEntry(String path) async {
    try {
      await _historyService.remove(path);

      _entries = _entries
          .where((entry) => entry.path != path)
          .toList();

      _errorMessage = null;

      notifyListeners();
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> clearHistory() async {
    try {
      await _historyService.clear();

      _entries = [];
      _errorMessage = null;

      notifyListeners();
    } catch (error) {
      _errorMessage = error.toString();
      notifyListeners();
      rethrow;
    }
  }
}
