import 'package:aqdy/features/chat/domain/attachment_rules.dart';
import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';
import 'package:flutter_test/flutter_test.dart';

ChatAttachment _file({
  String name = 'file',
  required String mimeType,
  int sizeBytes = 1000,
}) => ChatAttachment(name: name, mimeType: mimeType, sizeBytes: sizeBytes);

void main() {
  group('attachment MIME rules', () {
    test('accepts JPG, PNG, HEIC, HEIF and PDF', () {
      for (final mime in [
        'image/jpeg',
        'image/png',
        'image/heic',
        'image/heif',
        'application/pdf',
        'IMAGE/JPEG',
        'application/pdf; name=lease.pdf',
        ' image/PNG ; charset=binary',
      ]) {
        expect(
          isAllowedAttachment(_file(mimeType: mime)),
          isTrue,
          reason: mime,
        );
      }
    });

    test('rejects every other media type', () {
      for (final mime in [
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'text/plain',
        'application/vnd.ms-excel',
        'audio/mpeg',
        'video/mp4',
        'application/octet-stream',
        '',
      ]) {
        expect(
          isAllowedAttachment(_file(mimeType: mime)),
          isFalse,
          reason: mime,
        );
      }
    });

    test('pdf detection ignores parameters and case', () {
      expect(_file(mimeType: 'Application/PDF; x=y').isPdf, isTrue);
      expect(_file(mimeType: 'image/png').isPdf, isFalse);
    });

    test('maps picked file names to allowed MIME types', () {
      for (final entry in {
        'lease.pdf': 'application/pdf',
        'scan.JPG': 'image/jpeg',
        'page.jpeg': 'image/jpeg',
        'photo.png': 'image/png',
        'photo.HEIC': 'image/heic',
        'photo.heif': 'image/heif',
      }.entries) {
        expect(
          attachmentMimeTypeForFileName(entry.key),
          entry.value,
          reason: entry.key,
        );
      }
      expect(
        attachmentMimeTypeForFileName('notes.docx'),
        'application/octet-stream',
      );
      expect(
        attachmentMimeTypeForFileName('README'),
        'application/octet-stream',
      );
    });

    test('offers exactly the allowed extensions to the picker', () {
      expect(
        allowedAttachmentExtensions
            .map(
              (extension) => attachmentMimeTypeForFileName('file.$extension'),
            )
            .toSet(),
        allowedAttachmentMimeTypes,
      );
    });
  });

  group('validateAttachmentSelection', () {
    test('returns null for allowed files under the limits', () {
      final result = validateAttachmentSelection(
        pending: [_file(mimeType: 'application/pdf')],
        selected: [
          _file(mimeType: 'image/jpeg'),
          _file(mimeType: 'image/heic'),
        ],
      );
      expect(result, isNull);
    });

    test('rejects the whole selection if any file type is not allowed', () {
      expect(
        validateAttachmentSelection(
          pending: const [],
          selected: [
            _file(mimeType: 'image/png'),
            _file(mimeType: 'text/plain'),
          ],
        ),
        AttachmentRejection.unsupportedType,
      );
    });

    test('enforces the maximum file count', () {
      final pending = List.generate(
        maxAttachmentsPerMessage - 1,
        (i) => _file(name: '$i.png', mimeType: 'image/png', sizeBytes: 1),
      );
      expect(
        validateAttachmentSelection(
          pending: pending,
          selected: [_file(mimeType: 'image/png')],
        ),
        isNull,
      );
      expect(
        validateAttachmentSelection(
          pending: pending,
          selected: [
            _file(mimeType: 'image/png'),
            _file(mimeType: 'image/png'),
          ],
        ),
        AttachmentRejection.tooManyFiles,
      );
    });

    test('enforces the total size limit', () {
      final pending = [
        _file(
          mimeType: 'application/pdf',
          sizeBytes: maxTotalAttachmentBytes - 1024 * 1024,
        ),
      ];
      expect(
        validateAttachmentSelection(
          pending: pending,
          selected: [_file(mimeType: 'image/jpeg', sizeBytes: 1024 * 1024)],
        ),
        isNull,
      );
      expect(
        validateAttachmentSelection(
          pending: pending,
          selected: [_file(mimeType: 'image/jpeg', sizeBytes: 1024 * 1024 + 1)],
        ),
        AttachmentRejection.totalTooLarge,
      );
    });

    test('an empty selection is always fine', () {
      expect(
        validateAttachmentSelection(pending: const [], selected: const []),
        isNull,
      );
    });
  });
}
