import 'package:aqdy/features/chat/data/datasources/file_picker_attachment_picker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const lease = PickedDeviceFile(
    name: 'Lease.PDF',
    uri: _leaseUri,
    reportedBytes: 1200,
  );

  test('cancel returns no attachments', () async {
    const picker = FilePickerAttachmentPicker(pickFiles: _none);
    expect(await picker.pickAttachments(), isEmpty);
  });

  test('maps name, mime, reported size and source uri', () async {
    final picker = FilePickerAttachmentPicker(
      pickFiles: () async => [lease, _photo],
    );

    final files = await picker.pickAttachments();

    expect(files, hasLength(2));
    expect(files[0].name, 'Lease.PDF');
    expect(files[0].mimeType, 'application/pdf');
    expect(files[0].sizeBytes, 1200);
    expect(files[0].sourceUri, _leaseUri.toString());
    expect(files[1].mimeType, 'image/jpeg');
    expect(files[1].sizeBytes, 80);
    expect(files[1].sourceUri, _photoUri.toString());
  });

  test('reads the size when the picker did not report one', () async {
    final picker = FilePickerAttachmentPicker(
      pickFiles: () async => [
        PickedDeviceFile(
          name: 'scan.heic',
          uri: Uri.parse('file:///tmp/scan.heic'),
          readBytes: () async => 40,
        ),
      ],
    );

    final files = await picker.pickAttachments();

    expect(files.single.mimeType, 'image/heic');
    expect(files.single.sizeBytes, 40);
  });

  test('uses zero when the size cannot be read', () async {
    final picker = FilePickerAttachmentPicker(
      pickFiles: () async => [
        PickedDeviceFile(
          name: 'page.png',
          uri: Uri.parse('file:///tmp/page.png'),
          readBytes: () async => throw Exception('unreadable'),
        ),
      ],
    );

    expect((await picker.pickAttachments()).single.sizeBytes, 0);
  });
}

Future<List<PickedDeviceFile>> _none() async => const [];

const _leaseUri = Uri.parse('content://documents/lease');
const _photoUri = Uri.parse('file:///tmp/page.jpg');

final _photo = PickedDeviceFile(
  name: 'page.jpg',
  uri: _photoUri,
  readBytes: () async => 80,
);
