import 'dart:typed_data';

/// Saves an exported analysis PDF through the platform save dialog.
abstract interface class PdfFileSaver {
  /// Opens the save dialog for [fileName] with [bytes].
  ///
  /// Returns true when the file was saved, false when the user cancelled.
  Future<bool> savePdf({required String fileName, required Uint8List bytes});
}
