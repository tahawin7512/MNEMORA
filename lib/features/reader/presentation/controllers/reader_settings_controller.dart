
import 'package:flutter/foundation.dart';

import '../../domain/models/reader_settings.dart';
import '../../domain/services/reader_settings_service.dart';

class ReaderSettingsController extends ChangeNotifier {
  final ReaderSettingsService _service;

  ReaderSettings _settings = const ReaderSettings();

  Future<void> _saveQueue = Future<void>.value();
  Future<void>? _initializationFuture;

  bool _isInitialized = false;
  bool _isLoading = false;

  String? _errorMessage;

  ReaderSettingsController(this._service);

  ReaderSettings get settings => _settings;

  bool get isInitialized => _isInitialized;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  // --------------------------------------------------
  // INITIALIZATION
  // --------------------------------------------------

  Future<void> initialize() {
    if (_isInitialized) {
      return Future<void>.value();
    }

    return _initializationFuture ??=
        _performInitialization();
  }

  Future<void> _performInitialization() async {
    _isLoading = true;
    _errorMessage = null;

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
      _initializationFuture = null;

      notifyListeners();
    }
  }

  // --------------------------------------------------
  // UPDATE
  // --------------------------------------------------

  Future<void> update(
    ReaderSettings settings,
  ) async {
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

  // --------------------------------------------------
  // RESET
  // --------------------------------------------------

  Future<void> reset() async {
    if (!_isInitialized) {
      throw StateError(
        'Reader settings have not been initialized.',
      );
    }

    await update(
      const ReaderSettings(),
    );
  }
}
