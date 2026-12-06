import 'dart:convert';

import '../../../core/storage/storage_keys.dart';
import '../../../core/storage/storage_service.dart';
import '../domain/models/reader_settings.dart';
import '../domain/services/reader_settings_service.dart';

class LocalReaderSettingsService
    implements ReaderSettingsService {
  final StorageService _storage;

  LocalReaderSettingsService(this._storage);

  @override
  Future<ReaderSettings> load() async {
    final savedValue = await _storage.getString(
      StorageKeys.readerSettings,
    );

    if (savedValue == null || savedValue.isEmpty) {
      return const ReaderSettings();
    }

    try {
      final decoded = jsonDecode(savedValue);

      if (decoded is! Map) {
        return const ReaderSettings();
      }

      return ReaderSettings.fromJson(
        Map<String, dynamic>.from(decoded),
      );
    } catch (_) {
      return const ReaderSettings();
    }
  }

  @override
  Future<void> save(ReaderSettings settings) async {
    final encoded = jsonEncode(settings.toJson());

    await _storage.setString(
      StorageKeys.readerSettings,
      encoded,
    );
  }

  @override
  Future<void> reset() async {
    await _storage.remove(
      StorageKeys.readerSettings,
    );
  }
}
