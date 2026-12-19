import 'dart:io';
import 'dart:typed_data';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';

/// Reads the bytes of a locally picked attachment before uploading it.
///
/// Platform pickers copy the chosen file to the app cache and return a
/// `file://` URI, so only local file URIs are supported.
class AttachmentFileReader {
  const AttachmentFileReader();

  Future<Uint8List> read(ChatAttachment attachment) async {
    final sourceUri = attachment.sourceUri;
    if (sourceUri == null || sourceUri.isEmpty) {
      throw const ServerException(
        'The attachment file is missing.',
        statusCode: 400,
      );
    }

    final uri = Uri.tryParse(sourceUri);
    if (uri == null ||
        uri.scheme != 'file' ||
        (uri.host.isNotEmpty && uri.host != 'localhost')) {
      throw const ServerException(
        'The attachment file cannot be read.',
        statusCode: 400,
      );
    }

    try {
      final bytes = await File.fromUri(uri).readAsBytes();
      return bytes;
    } on FileSystemException {
      throw const ServerException(
        'The attachment file cannot be read.',
        statusCode: 400,
      );
    } on ArgumentError {
      throw const ServerException(
        'The attachment file cannot be read.',
        statusCode: 400,
      );
    }
  }
}
