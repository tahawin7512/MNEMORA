abstract final class FileNameUtils {
  static String extensionOf(String fileName) {
    final index = fileName.lastIndexOf('.');

    if (index < 0 || index == fileName.length - 1) {
      return '';
    }

    return fileName.substring(index + 1).toLowerCase();
  }

  static String nameWithoutExtension(String fileName) {
    final index = fileName.lastIndexOf('.');

    if (index <= 0) {
      return fileName;
    }

    return fileName.substring(0, index);
  }

  static bool hasExtension(String fileName) {
    return extensionOf(fileName).isNotEmpty;
  }
}
