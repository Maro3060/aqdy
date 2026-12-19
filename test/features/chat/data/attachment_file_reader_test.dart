import 'dart:io';
import 'dart:typed_data';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/chat/data/datasources/attachment_file_reader.dart';
import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const reader = AttachmentFileReader();

  test('reads the bytes of a picked file from its file URI', () async {
    final directory = await Directory.systemTemp.createTemp('aqdy_reader_');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}${Platform.pathSeparator}lease.pdf');
    await file.writeAsBytes([37, 80, 68, 70]);

    final attachment = ChatAttachment(
      name: 'lease.pdf',
      mimeType: 'application/pdf',
      sizeBytes: 4,
      sourceUri: file.uri.toString(),
    );

    expect(await reader.read(attachment), Uint8List.fromList([37, 80, 68, 70]));
  });

  test('rejects a missing, non-file or unreadable attachment URI', () async {
    final cases = <String?>[
      null,
      '',
      'content://documents/lease',
      'file://remote-host/lease.pdf',
      Uri.file(
        '${Directory.systemTemp.path}${Platform.pathSeparator}missing-aqdy.pdf',
      ).toString(),
    ];

    for (final sourceUri in cases) {
      final attachment = ChatAttachment(
        name: 'lease.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 4,
        sourceUri: sourceUri,
      );
      await expectLater(
        reader.read(attachment),
        throwsA(isA<ServerException>()),
        reason: '$sourceUri',
      );
    }
  });
}
