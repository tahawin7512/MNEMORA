import 'package:flutter/foundation.dart';

import '../../domain/models/reader_settings.dart';
import '../../domain/services/reader_settings_service.dart';

class ReaderSettingsController extends ChangeNotifier {
  final ReaderSettingsService _service;

  ReaderSettings _settings = const ReaderSettings();
  ReaderSettings _persistedSettings =
      const ReaderSettings();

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
      final loadedSettings = await _service.load();

      _settings = loadedSettings;
      _persistedSettings = loadedSettings;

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

    _settings = settings;
    _errorMessage = null;

    notifyListeners();

    final saveOperation = _saveQueue.then((_) async {
      await _service.save(settings);

      _persistedSettings = settings;
    });

    // Keep the queue usable after a failed save.
    _saveQueue = saveOperation.catchError(
      (Object error) {
        // The individual update still receives the error below.
      },
    );

    try {
      await saveOperation;
    } catch (error) {
      // Do not overwrite a newer update with an older failed one.
      if (identical(_settings, settings)) {
        _settings = _persistedSettings;
        _errorMessage = error.toString();

        notifyListeners();
      }

      rethrow;
    }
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
