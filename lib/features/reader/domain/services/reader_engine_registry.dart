import '../exceptions/unsupported_reader_format_exception.dart';
import 'reader_engine.dart';

class ReaderEngineRegistry {
  final Map<String, ReaderEngine> _enginesByExtension = {};
  final Map<String, ReaderEngine> _enginesById = {};

  ReaderEngineRegistry({
    Iterable<ReaderEngine> engines = const [],
  }) {
    for (final engine in engines) {
      register(engine);
    }
  }

  List<ReaderEngine> get engines {
    return List.unmodifiable(_enginesById.values);
  }

  List<String> get supportedExtensions {
    final extensions = _enginesByExtension.keys.toList();
    extensions.sort();
    return List.unmodifiable(extensions);
  }

  int get engineCount => _enginesById.length;

  int get supportedFormatCount => _enginesByExtension.length;

  void register(ReaderEngine engine) {
    final id = engine.id.trim();

    if (id.isEmpty) {
      throw ArgumentError('Reader engine ID cannot be empty.');
    }

    if (_enginesById.containsKey(id)) {
      throw StateError(
        'A reader engine with ID "$id" is already registered.',
      );
    }

    if (engine.supportedExtensions.isEmpty) {
      throw ArgumentError(
        'Reader engine "$id" must support at least one extension.',
      );
    }

    final normalizedExtensions = engine.supportedExtensions
        .map(_normalizeExtension)
        .toSet();

    if (normalizedExtensions.contains('')) {
      throw ArgumentError(
        'Reader engine "$id" contains an empty extension.',
      );
    }

    for (final extension in normalizedExtensions) {
      final existingEngine = _enginesByExtension[extension];

      if (existingEngine != null) {
        throw StateError(
          'Extension ".$extension" is already registered '
          'by engine "${existingEngine.id}".',
        );
      }
    }

    _enginesById[id] = engine;

    for (final extension in normalizedExtensions) {
      _enginesByExtension[extension] = engine;
    }
  }

  ReaderEngine? findForExtension(String extension) {
    final normalized = _normalizeExtension(extension);

    if (normalized.isEmpty) {
      return null;
    }

    return _enginesByExtension[normalized];
  }

  ReaderEngine requireForExtension(String extension) {
    final normalized = _normalizeExtension(extension);
    final engine = findForExtension(normalized);

    if (engine == null) {
      throw UnsupportedReaderFormatException(
        extension: normalized,
        supportedExtensions: supportedExtensions,
      );
    }

    return engine;
  }

  bool supportsExtension(String extension) {
    return findForExtension(extension) != null;
  }

  ReaderEngine? findById(String id) {
    return _enginesById[id.trim()];
  }

  static String _normalizeExtension(String extension) {
    final normalized = extension.trim().toLowerCase();

    if (normalized.startsWith('.')) {
      return normalized.substring(1);
    }

    return normalized;
  }
}
