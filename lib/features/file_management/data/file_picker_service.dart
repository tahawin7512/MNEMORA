import 'package:file_picker/file_picker.dart';

import '../../../../core/utils/file_extensions.dart';
import '../domain/models/selected_file.dart';
import '../domain/services/file_selection_service.dart';

class FilePickerService implements FileSelectionService {
  @override
  Future<SelectedFile?> pickSupportedFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: FileExtensions.all,
      allowMultiple: false,
      withData: false,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final file = result.files.single;

    final path = file.path;

    if (path == null || path.isEmpty) {
      throw StateError(
        'The selected file path is unavailable.',
      );
    }

    final extension = file.extension?.toLowerCase() ?? '';

    if (!FileExtensions.isSupported(extension)) {
      throw UnsupportedError(
        'This file format is not supported.',
      );
    }

    return SelectedFile(
      name: file.name,
      path: path,
      extension: extension,
      size: file.size,
    );
  }
}
