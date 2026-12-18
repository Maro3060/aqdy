import 'package:equatable/equatable.dart';

/// A file the user attaches to a message.
///
/// The app checks [mimeType] before uploading and the server checks the file
/// content again.
class ChatAttachment extends Equatable {
  const ChatAttachment({
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
    this.sourceUri,
  });

  final String name;

  /// Media type as reported by the picker, e.g. `application/pdf`.
  final String mimeType;

  final int sizeBytes;

  /// Device URI of a file chosen on this phone (`file://` or `content://`).
  /// Null for attachments that were not picked locally.
  final String? sourceUri;

  /// Lower-cased type without parameters, e.g. `image/jpeg; name=x` ->
  /// `image/jpeg`.
  String get normalizedMimeType => normalizeMimeType(mimeType);

  bool get isPdf => normalizedMimeType == 'application/pdf';

  @override
  List<Object?> get props => [name, mimeType, sizeBytes, sourceUri];
}

String normalizeMimeType(String raw) =>
    raw.split(';').first.trim().toLowerCase();
