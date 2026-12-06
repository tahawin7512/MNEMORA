import 'package:flutter/foundation.dart';

import '../../domain/models/reading_history_entry.dart';
import '../../domain/services/reading_history_service.dart';

class ReadingHistoryController extends ChangeNotifier {
  final ReadingHistoryService _historyService;

  List<ReadingHistoryEntry> _entries = [];

  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  ReadingHistoryController(this._historyService);

  List<ReadingHistoryEntry> get entries =>
      List.unmodifiable(_entries);

  bool get isLoading => _isLoading;

  bool get isInitialized => _isInitialized;

  bool get isEmpty => _entries.isEmpty;

  int get entryCount => _entries.length;

  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    if (_isInitialized || _isLoading) return;

    await loadHistory();
  }

  Future<void> loadHistory() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _entries = await _historyService.getHistory();
      _isInitialized = true;
    } catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> removeEntry(String path) async {
    try {
      await _historyService.remove(path);

      _entries = _entries
          .where((entry) => entry.path != path)
          .toList();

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
