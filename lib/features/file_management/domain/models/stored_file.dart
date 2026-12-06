class StoredFile {
  final String name;
  final String path;
  final String extension;
  final int size;
  final DateTime importedAt;

  const StoredFile({
    required this.name,
    required this.path,
    required this.extension,
    required this.size,
    required this.importedAt,
  });

  String get displayName => name;

  double get sizeInMegabytes {
    return size / (1024 * 1024);
  }

  StoredFile copyWith({
    String? name,
    String? path,
    String? extension,
    int? size,
    DateTime? importedAt,
  }) {
    return StoredFile(
      name: name ?? this.name,
      path: path ?? this.path,
      extension: extension ?? this.extension,
      size: size ?? this.size,
      importedAt: importedAt ?? this.importedAt,
    );
  }
}
