import 'package:material_ui/material_ui.dart';

/// Rounded neutral block used as a skeleton while a streaming part has not
/// arrived yet.
class ChatSkeletonBox extends StatelessWidget {
  const ChatSkeletonBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.radius = 8,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A few skeleton lines standing in for a paragraph of text.
class ChatSkeletonLines extends StatelessWidget {
  const ChatSkeletonLines({
    super.key,
    this.lines = 3,
    this.lineHeight = 12,
    this.lastLineFraction = 0.6,
  });

  final int lines;
  final double lineHeight;
  final double lastLineFraction;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < lines; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              ChatSkeletonBox(
                width: i == lines - 1 && lines > 1
                    ? width * lastLineFraction
                    : width,
                height: lineHeight,
              ),
            ],
          ],
        );
      },
    );
  }
}
