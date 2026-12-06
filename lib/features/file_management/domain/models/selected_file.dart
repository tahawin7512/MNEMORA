class SelectedFile {
  final String name;
  final String path;
  final String extension;
  final int size;

  const SelectedFile({
    required this.name,
    required this.path,
    required this.extension,
    required this.size,
  });

  String get displayName => name;

  double get sizeInMegabytes => size / (1024 * 1024);
}
