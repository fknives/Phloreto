/// Opens the native folder picker. Returns null when the user cancels.
abstract interface class FolderPicker {
  Future<String?> pick({String? confirmButtonText});
}
