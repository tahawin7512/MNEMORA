class ReadingHistoryEntry {
  final String path;
  final String name;
  final String extension;
  final int fileSize;
  final int currentPage;
  final int totalPages;
  final DateTime lastOpenedAt;

  const ReadingHistoryEntry({
    required this.path,
    required this.name,
    required this.extension,
    required this.fileSize,
    this.currentPage = 0,
    this.totalPages = 0,
    required this.lastOpenedAt,
  });

  double get progress {
    if (totalPages <= 0) return 0.0;

    return (currentPage / totalPages)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  ReadingHistoryEntry copyWith({
    String? path,
    String? name,
    String? extension,
    int? fileSize,
    int? currentPage,
    int? totalPages,
    DateTime? lastOpenedAt,
  }) {
    return ReadingHistoryEntry(
      path: path ?? this.path,
      name: name ?? this.name,
      extension: extension ?? this.extension,
      fileSize: fileSize ?? this.fileSize,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'path': path,
      'name': name,
      'extension': extension,
      'fileSize': fileSize,
      'currentPage': currentPage,
      'totalPages': totalPages,
      'lastOpenedAt': lastOpenedAt.toIso8601String(),
    };
  }

  factory ReadingHistoryEntry.fromJson(
    Map<String, dynamic> json,
  ) {
    return ReadingHistoryEntry(
      path: json['path'] as String,
      name: json['name'] as String,
      extension: json['extension'] as String,
      fileSize: json['fileSize'] as int,
      currentPage: json['currentPage'] as int? ?? 0,
      totalPages: json['totalPages'] as int? ?? 0,
      lastOpenedAt: DateTime.parse(
        json['lastOpenedAt'] as String,
      ),
    );
  }
}
