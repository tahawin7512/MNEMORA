abstract final class FileExtensions {
  static const List<String> documents = [
    'pdf',
    'html',
    'htm',
    'mhtml',
    'mht',
  ];

  static const List<String> archives = [
    'cbz',
    'zip',
  ];

  static const List<String> images = [
    'jpg',
    'jpeg',
    'png',
    'gif',
    'bmp',
    'webp',
  ];

  static const List<String> get all => [
        ...documents,
        ...archives,
        ...images,
      ];

  static bool isSupported(String extension) {
    return all.contains(
      extension.toLowerCase().replaceFirst('.', ''),
    );
  }

  static bool isImage(String extension) {
    return images.contains(
      extension.toLowerCase().replaceFirst('.', ''),
    );
  }

  static bool isArchive(String extension) {
    return archives.contains(
      extension.toLowerCase().replaceFirst('.', ''),
    );
  }
}
