class ReaderFile {
  final String name;
  final String path;
  final String extension;
  final int size;
  final int initialPageNumber;

  ReaderFile({
    required this.name,
    required this.path,
    required String extension,
    required this.size,
    this.initialPageNumber = 1,
  })  : extension = _normalizeExtension(extension),
        assert(initialPageNumber >= 1);

  static String _normalizeExtension(String value) {
    final normalized = value.trim().toLowerCase();

    return normalized.startsWith('.')
        ? normalized.substring(1)
        : normalized;
  }

  String get displayName => name;

  double get sizeInMegabytes => size / (1024 * 1024);

  bool get hasValidPath => path.trim().isNotEmpty;

  @override
  String toString() {
    return 'ReaderFile('
        'name: $name, '
        'extension: $extension, '
        'path: $path, '
        'initialPageNumber: $initialPageNumber'
        ')';
  }
}
