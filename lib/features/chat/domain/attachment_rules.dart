import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';

/// Contract limits (`docs/api-contract.md`, "Chats and messages").
const maxAttachmentsPerMessage = 10;
const maxTotalAttachmentBytes = 20 * 1024 * 1024;

/// Only images and PDFs are accepted (product invariant).
const allowedAttachmentMimeTypes = {
  'image/jpeg',
  'image/png',
  'image/heic',
  'image/heif',
  'application/pdf',
};

/// File-name extensions offered in the device file picker, mapped to the
/// allowed media types above.
const attachmentMimeByExtension = <String, String>{
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'heic': 'image/heic',
  'heif': 'image/heif',
  'pdf': 'application/pdf',
};

/// Extensions the picker can filter on, dot-less as the plugin expects.
List<String> get allowedAttachmentExtensions =>
    attachmentMimeByExtension.keys.toList(growable: false);

/// Best-effort media type from a file name, for pickers that only report the
/// name. Unknown extensions map to `application/octet-stream` so
/// [isAllowedAttachment] rejects them.
String attachmentMimeTypeForFileName(String fileName) {
  final dot = fileName.lastIndexOf('.');
  final extension = dot == -1 ? '' : fileName.substring(dot + 1).toLowerCase();
  return attachmentMimeByExtension[extension] ?? 'application/octet-stream';
}

bool isAllowedAttachment(ChatAttachment attachment) =>
    allowedAttachmentMimeTypes.contains(attachment.normalizedMimeType);

/// Why a selection cannot be attached, or null when it can.
enum AttachmentRejection { unsupportedType, tooManyFiles, totalTooLarge }

/// Checks [selected] against the message's pending files and the contract
/// limits. Rejects the whole selection when any file is not allowed.
AttachmentRejection? validateAttachmentSelection({
  required List<ChatAttachment> pending,
  required List<ChatAttachment> selected,
}) {
  if (selected.isEmpty) return null;
  if (selected.any((attachment) => !isAllowedAttachment(attachment))) {
    return AttachmentRejection.unsupportedType;
  }
  if (pending.length + selected.length > maxAttachmentsPerMessage) {
    return AttachmentRejection.tooManyFiles;
  }
  final totalBytes =
      pending.fold<int>(0, (sum, file) => sum + file.sizeBytes) +
      selected.fold<int>(0, (sum, file) => sum + file.sizeBytes);
  if (totalBytes > maxTotalAttachmentBytes) {
    return AttachmentRejection.totalTooLarge;
  }
  return null;
}
