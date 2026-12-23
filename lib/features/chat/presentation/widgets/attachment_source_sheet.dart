import 'package:aqdy/features/chat/domain/repositories/attachment_picker.dart';
import 'package:aqdy/features/chat/l10n/generated/chat_l10n_extension.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet with the attach sources: camera, device files and Drive.
Future<AttachmentSource?> showAttachmentSourceSheet(BuildContext context) {
  return showModalBottomSheet<AttachmentSource>(
    context: context,
    showDragHandle: true,
    builder: (context) => const _AttachmentSourceSheet(),
  );
}

class _AttachmentSourceSheet extends StatelessWidget {
  const _AttachmentSourceSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.chatL10n;

    final sources = <(AttachmentSource, IconData, String)>[
      (
        AttachmentSource.camera,
        Icons.photo_camera_outlined,
        l10n.attachFromCamera,
      ),
      (
        AttachmentSource.device,
        Icons.folder_open_outlined,
        l10n.attachFromDevice,
      ),
      (AttachmentSource.drive, Icons.cloud_outlined, l10n.attachFromDrive),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.attachMenuTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 14),
            for (final (source, icon, label) in sources)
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
                    onTap: () => Navigator.of(context).pop(source),
                    leading: Icon(icon, color: colors.primary),
                    title: Text(label),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.attachMenuCancel),
            ),
          ],
        ),
      ),
    );
  }
}
