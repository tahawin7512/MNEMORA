import 'package:flutter/foundation.dart';

import '../../domain/models/reader_settings.dart';
import '../../domain/services/reader_settings_service.dart';

class ReaderSettingsController extends ChangeNotifier {
  final ReaderSettingsService _service;

  ReaderSettings _settings = const ReaderSettings();

  Future<void> _saveQueue = Future<void>.value();

  bool _isInitialized = false;
  bool _isLoading = false;

  String? _errorMessage;

  ReaderSettingsController(this._service);

  ReaderSettings get settings => _settings;

  bool get isInitialized => _isInitialized;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    if (_isInitialized || _isLoading) {
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      _settings = await _service.load();
      _isInitialized = true;
      _errorMessage = null;
    } catch (error) {
      _errorMessage = error.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> update(ReaderSettings settings) async {
    if (!_isInitialized) {
      throw StateError(
        'Reader settings have not been initialized.',
      );
    }

    final previousSettings = _settings;

    _settings = settings;
    _errorMessage = null;

    notifyListeners();

    final saveOperation = _saveQueue.then((_) async {
      await _service.save(settings);
    });

    _saveQueue = saveOperation.catchError(
      (Object error) {
        if (identical(_settings, settings)) {
          _settings = previousSettings;
          _errorMessage = error.toString();

          notifyListeners();
        }
      },
    );

    await _saveQueue;
  }

  Future<void> reset() async {
    if (!_isInitialized) {
      throw StateError(
        'Reader settings have not been initialized.',
      );
    }

    await update(const ReaderSettings());
  }
}
