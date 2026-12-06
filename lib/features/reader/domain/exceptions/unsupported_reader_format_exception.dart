class UnsupportedReaderFormatException implements Exception {
  final String extension;
  final List<String> supportedExtensions;

  const UnsupportedReaderFormatException({
    required this.extension,
    required this.supportedExtensions,
  });

  @override
  String toString() {
    final formattedExtension =
        extension.isEmpty ? '(unknown)' : '.$extension';

    if (supportedExtensions.isEmpty) {
      return 'No reader engine is currently registered for '
          '$formattedExtension.';
    }

    return 'No reader engine supports $formattedExtension. '
        'Supported formats: ${supportedExtensions.map((e) => '.$e').join(', ')}.';
  }
}
