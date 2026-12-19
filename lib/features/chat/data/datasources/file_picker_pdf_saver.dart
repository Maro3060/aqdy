import 'dart:typed_data';

import 'package:aqdy/features/chat/domain/repositories/pdf_file_saver.dart';
import 'package:file_picker/file_picker.dart';

typedef SavePdfFile = Future<Uri?> Function({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
});

/// Saves the analysis PDF with the system save dialog (`file_picker`).
class FilePickerPdfSaver implements PdfFileSaver {
  const FilePickerPdfSaver({this.saveFile = savePdfFile});

  final SavePdfFile saveFile;

  @override
  Future<bool> savePdf({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final saved = await saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/pdf',
    );
    return saved != null;
  }
}

/// Default saver: Android's document "Save as" dialog / iOS share sheet.
Future<Uri?> savePdfFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) => FilePicker.saveFile(fileName: fileName, bytes: bytes, mimeType: mimeType);
