import '../models/selected_file.dart';

abstract interface class FileSelectionService {
  Future<SelectedFile?> pickSupportedFile();
}
