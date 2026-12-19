import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';

/// Lets the user choose files from the device's file browser.
abstract interface class AttachmentPicker {
  /// Returns the chosen files, or an empty list when the picker is dismissed.
  Future<List<ChatAttachment>> pickAttachments();
}
