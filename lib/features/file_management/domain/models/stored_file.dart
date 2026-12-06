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

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'path': path,
      'extension': extension,
      'size': size,
      'importedAt': importedAt.toIso8601String(),
    };
  }

  factory StoredFile.fromJson(
    Map<String, dynamic> json,
  ) {
    return StoredFile(
      name: json['name'] as String,
      path: json['path'] as String,
      extension: json['extension'] as String,
      size: json['size'] as int,
      importedAt: DateTime.parse(
        json['importedAt'] as String,
      ),
    );
  }
}
