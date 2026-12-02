import 'package:file_selector/file_selector.dart';

import 'folder_picker.dart';

class FileSelectorFolderPicker implements FolderPicker {
  const FileSelectorFolderPicker();

  @override
  Future<String?> pick({String? confirmButtonText}) {
    return getDirectoryPath(confirmButtonText: confirmButtonText);
  }
}
