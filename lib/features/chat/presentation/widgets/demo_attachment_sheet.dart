import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';
import 'package:aqdy/features/chat/l10n/generated/chat_l10n_extension.dart';
import 'package:aqdy/features/chat/presentation/chat_messages.dart';
import 'package:material_ui/material_ui.dart';

/// Made-up files used by the demo picker until the G5 file-picker package
/// lands. One unsupported file is included to exercise the MIME validation.
const demoAttachments = <ChatAttachment>[
  ChatAttachment(
    name: 'lease_agreement.pdf',
    mimeType: 'application/pdf',
    sizeBytes: 1_258_291,
  ),
  ChatAttachment(
    name: 'lease_page_1.jpg',
    mimeType: 'image/jpeg',
    sizeBytes: 862_208,
  ),
  ChatAttachment(
    name: 'id_scan.heic',
    mimeType: 'image/heic',
    sizeBytes: 1_153_434,
  ),
  ChatAttachment(
    name: 'meeting_notes.docx',
    mimeType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    sizeBytes: 20_480,
  ),
];

/// Opens the demo attachment picker and returns the chosen file, or null when
/// dismissed.
Future<ChatAttachment?> showDemoAttachmentSheet(BuildContext context) {
  return showModalBottomSheet<ChatAttachment>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => const _DemoAttachmentSheet(),
  );
}

class _DemoAttachmentSheet extends StatelessWidget {
  const _DemoAttachmentSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.chatL10n;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.only(
          start: 20,
          end: 20,
          bottom: 20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.attachSheetTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              l10n.attachSheetSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            for (final file in demoAttachments)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 8),
                child: Material(
                  color: colors.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () => Navigator.of(context).pop(file),
                    leading: Icon(
                      file.isPdf
                          ? Icons.picture_as_pdf_outlined
                          : file.normalizedMimeType.startsWith('image/')
                          ? Icons.image_outlined
                          : Icons.insert_drive_file_outlined,
                      color: colors.primary,
                    ),
                    title: Text(file.name, maxLines: 1),
                    trailing: Text(
                      l10n.fileSize(file.sizeBytes),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.attachSheetCancel),
            ),
          ],
        ),
      ),
    );
  }
}
