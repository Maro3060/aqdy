import 'package:material_ui/material_ui.dart';

/// Small local Markdown renderer for the analysis explanation and follow-up
/// answers. Supports headings, paragraphs, bullet/numbered lists and bold
/// text. Swap for the G5 Markdown package when it lands.
class ChatMarkdown extends StatelessWidget {
  const ChatMarkdown(this.markdown, {super.key});

  final String markdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final blocks = _parseBlocks(markdown);
    if (blocks.isEmpty) return const SizedBox.shrink();

    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurface,
      height: 1.45,
    );
    final boldStyle = bodyStyle?.copyWith(fontWeight: FontWeight.w700);

    final widgets = <Widget>[];
    for (var i = 0; i < blocks.length; i++) {
      if (i > 0) widgets.add(const SizedBox(height: 10));
      widgets.add(_buildBlock(context, blocks[i], bodyStyle, boldStyle));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: widgets,
    );
  }

  Widget _buildBlock(
    BuildContext context,
    _Block block,
    TextStyle? bodyStyle,
    TextStyle? boldStyle,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return switch (block.kind) {
      _BlockKind.heading1 => Text.rich(
        TextSpan(children: _inline(block.text, bodyStyle, boldStyle)),
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: colors.onSurface,
        ),
      ),
      _BlockKind.heading2 => Text.rich(
        TextSpan(children: _inline(block.text, bodyStyle, boldStyle)),
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: colors.onSurface,
        ),
      ),
      _BlockKind.heading3 => Text.rich(
        TextSpan(children: _inline(block.text, bodyStyle, boldStyle)),
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: colors.onSurface,
        ),
      ),
      _BlockKind.paragraph => Text.rich(
        TextSpan(children: _inline(block.text, bodyStyle, boldStyle)),
        style: bodyStyle,
      ),
      _BlockKind.bullet => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 8, end: 8),
            child: Icon(Icons.circle, size: 4, color: colors.onSurfaceVariant),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(children: _inline(block.text, bodyStyle, boldStyle)),
              style: bodyStyle,
            ),
          ),
        ],
      ),
      _BlockKind.numbered => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: Text('${block.number}.', style: bodyStyle),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(children: _inline(block.text, bodyStyle, boldStyle)),
              style: bodyStyle,
            ),
          ),
        ],
      ),
    };
  }

  static List<InlineSpan> _inline(
    String text,
    TextStyle? bodyStyle,
    TextStyle? boldStyle,
  ) {
    final spans = <InlineSpan>[];
    final parts = text.split('**');
    for (var i = 0; i < parts.length; i++) {
      final part = parts[i];
      if (part.isEmpty) continue;
      spans.add(TextSpan(text: part, style: i.isOdd ? boldStyle : bodyStyle));
    }
    return spans;
  }

  static List<_Block> _parseBlocks(String source) {
    final blocks = <_Block>[];
    final paragraph = <String>[];

    void flushParagraph() {
      if (paragraph.isEmpty) return;
      blocks.add(_Block(_BlockKind.paragraph, paragraph.join('\n')));
      paragraph.clear();
    }

    final lines = source.trim().split('\n');
    for (final rawLine in lines) {
      final line = rawLine.trimRight();
      final trimmed = line.trimLeft();
      if (trimmed.isEmpty) {
        flushParagraph();
        continue;
      }
      if (trimmed.startsWith('### ')) {
        flushParagraph();
        blocks.add(_Block(_BlockKind.heading3, trimmed.substring(4).trim()));
      } else if (trimmed.startsWith('## ')) {
        flushParagraph();
        blocks.add(_Block(_BlockKind.heading2, trimmed.substring(3).trim()));
      } else if (trimmed.startsWith('# ')) {
        flushParagraph();
        blocks.add(_Block(_BlockKind.heading1, trimmed.substring(2).trim()));
      } else if (trimmed.startsWith('- ')) {
        flushParagraph();
        blocks.add(_Block(_BlockKind.bullet, trimmed.substring(2).trim()));
      } else if (_numbered.hasMatch(trimmed)) {
        flushParagraph();
        final match = _numbered.firstMatch(trimmed)!;
        blocks.add(
          _Block(
            _BlockKind.numbered,
            match.group(2)!.trim(),
            number: int.parse(match.group(1)!),
          ),
        );
      } else {
        paragraph.add(trimmed);
      }
    }
    flushParagraph();
    return blocks;
  }

  static final _numbered = RegExp(r'^(\d+)\.\s+(.*)$');
}

enum _BlockKind { heading1, heading2, heading3, paragraph, bullet, numbered }

class _Block {
  const _Block(this.kind, this.text, {this.number});

  final _BlockKind kind;
  final String text;
  final int? number;
}
