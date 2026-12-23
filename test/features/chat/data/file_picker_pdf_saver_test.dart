import 'dart:typed_data';

import 'package:aqdy/features/chat/data/datasources/file_picker_pdf_saver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final bytes = Uint8List.fromList([37, 80, 68, 70]);

  test('saves with application/pdf and returns true when saved', () async {
    String? savedName;
    Uint8List? savedBytes;
    String? savedMime;
    final saver = FilePickerPdfSaver(
      saveFile:
          ({
            required String fileName,
            required Uint8List bytes,
            required String mimeType,
          }) async {
            savedName = fileName;
            savedBytes = bytes;
            savedMime = mimeType;
            return Uri.parse('content://downloads/report.pdf');
          },
    );

    final saved = await saver.savePdf(
      fileName: 'aqdy-report-analysis-1.pdf',
      bytes: bytes,
    );

    expect(saved, isTrue);
    expect(savedName, 'aqdy-report-analysis-1.pdf');
    expect(savedBytes, bytes);
    expect(savedMime, 'application/pdf');
  });

  test('returns false when the save dialog is cancelled', () async {
    final saver = FilePickerPdfSaver(
      saveFile: ({
        required String fileName,
        required Uint8List bytes,
        required String mimeType,
      }) async => null,
    );

    expect(
      await saver.savePdf(fileName: 'aqdy-report-analysis-1.pdf', bytes: bytes),
      isFalse,
    );
  });
}
