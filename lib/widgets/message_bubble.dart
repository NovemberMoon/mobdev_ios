import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/chat_message.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isOwn;
  final String? thumbnailUrl;
  final Map<String, String>? imageHeaders;
  final VoidCallback? onImageTap;
  final VoidCallback? onRetry;
  final VoidCallback? onReturnToEditor;
  final VoidCallback? onDismiss;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isOwn,
    this.thumbnailUrl,
    this.imageHeaders,
    this.onImageTap,
    this.onRetry,
    this.onReturnToEditor,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.l10n;
    final maxBubbleWidth = math.min(
      MediaQuery.sizeOf(context).width * 0.78,
      320.0,
    );

    final bubbleColor =
        isOwn ? colors.primaryContainer : colors.surfaceContainerHighest;
    final textColor = isOwn ? colors.onPrimaryContainer : colors.onSurface;
    final metaColor = isOwn
        ? colors.onPrimaryContainer.withValues(alpha: 0.72)
        : colors.onSurfaceVariant;

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(16),
        topRight: const Radius.circular(16),
        bottomLeft: Radius.circular(isOwn ? 16 : 4),
        bottomRight: Radius.circular(isOwn ? 4 : 16),
      ),
    );

    final showAuthor = !isOwn && message.from.isNotEmpty;
    final showExplicitStatus =
        isOwn && (message.isLocal || message.status != MessageSendStatus.sent);
    final timeText = _formatTime(message.time);

    return Align(
      alignment: isOwn ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxBubbleWidth),
        child: Card(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          color: bubbleColor,
          elevation: 0,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showAuthor)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
                    child: Text(
                      message.from,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (message.isImage)
                  _buildImageSection(
                    context,
                    colors,
                    l10n,
                    showAuthor: showAuthor,
                    timeText:
                        !message.isText && !showExplicitStatus ? timeText : '',
                  ),
                if (message.isText)
                  _buildTextSection(
                    theme,
                    textColor,
                    metaColor,
                    showAuthor: showAuthor,
                    showCornerMeta:
                        !showExplicitStatus && (timeText.isNotEmpty || isOwn),
                    timeText: timeText,
                  ),
                if (showExplicitStatus)
                  _buildStatusFooter(theme, colors, metaColor, l10n, timeText),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextSection(
    ThemeData theme,
    Color textColor,
    Color metaColor, {
    required bool showAuthor,
    required bool showCornerMeta,
    required String timeText,
  }) {
    final topPadding = (showAuthor && !message.isImage) ? 0.0 : 7.0;
    final textStyle = theme.textTheme.bodyMedium?.copyWith(
      color: textColor,
      height: 1.32,
    );

    if (!showCornerMeta) {
      return Padding(
        padding: EdgeInsets.fromLTRB(12, topPadding, 12, 4),
        child: Text(message.text!, style: textStyle),
      );
    }

    final metaStyle = theme.textTheme.labelSmall?.copyWith(fontSize: 10.5);
    final reservedText =
        ' \u00A0$timeText${isOwn ? '\u00A0\u00A0\u00A0\u00A0\u00A0\u00A0' : ''}';

    return Stack(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(12, topPadding, 12, 7),
          child: Text.rich(
            TextSpan(
              text: message.text!,
              style: textStyle,
              children: [
                TextSpan(
                  text: reservedText,
                  style: metaStyle?.copyWith(color: Colors.transparent),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          right: 10,
          bottom: 5,
          child: ExcludeSemantics(
            child: _buildCornerTime(theme, metaColor, timeText),
          ),
        ),
      ],
    );
  }

  Widget _buildImageSection(
    BuildContext context,
    ColorScheme colors,
    AppLocalizations l10n, {
    required bool showAuthor,
    required String timeText,
  }) {
    final Widget imageContent;
    if (message.hasServerImage && thumbnailUrl != null) {
      imageContent = Image.network(
        thumbnailUrl!,
        headers: imageHeaders,
        fit: BoxFit.cover,
        width: 230,
        height: 180,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const SizedBox(
            width: 230,
            height: 180,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return _buildBrokenImage(context, colors, l10n);
        },
      );
    } else if (message.hasLocalImage) {
      imageContent = Image.file(
        File(message.localImagePath!),
        fit: BoxFit.cover,
        width: 230,
        height: 180,
        errorBuilder: (context, error, stackTrace) {
          return _buildBrokenImage(context, colors, l10n);
        },
      );
    } else {
      imageContent = _buildBrokenImage(context, colors, l10n);
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        4,
        showAuthor ? 2 : 4,
        4,
        message.isText ? 0 : 4,
      ),
      child: Semantics(
        button: onImageTap != null,
        label: l10n.imageOpenSemantic,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 230,
            height: 180,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Material(
                  color: colors.surfaceContainerLow,
                  child: InkWell(
                    onTap: onImageTap,
                    child: imageContent,
                  ),
                ),
                if (timeText.isNotEmpty)
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: _buildCornerTime(
                        Theme.of(context),
                        Colors.white,
                        timeText,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrokenImage(
    BuildContext context,
    ColorScheme colors,
    AppLocalizations l10n,
  ) {
    return SizedBox(
      width: 230,
      height: 180,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.broken_image_outlined, color: colors.onSurfaceVariant),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              l10n.imageLoadError,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCornerTime(ThemeData theme, Color color, String timeText) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (timeText.isNotEmpty)
          Text(
            timeText,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10.5,
              color: color,
            ),
          ),
        if (isOwn && message.status == MessageSendStatus.sent) ...[
          if (timeText.isNotEmpty) const SizedBox(width: 3),
          Icon(Icons.done, size: 13, color: color),
        ],
      ],
    );
  }

  Widget _buildStatusFooter(
    ThemeData theme,
    ColorScheme colors,
    Color metaColor,
    AppLocalizations l10n,
    String timeText,
  ) {
    final isFailed = message.status == MessageSendStatus.unconfirmed;
    final statusColor = isFailed ? colors.error : metaColor;
    final statusText = switch (message.status) {
      MessageSendStatus.sending => l10n.statusSending,
      MessageSendStatus.sent => l10n.statusSent,
      MessageSendStatus.unconfirmed => l10n.statusSendUnconfirmed,
    };

    final compactOutlinedStyle = OutlinedButton.styleFrom(
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      minimumSize: const Size(0, 30),
      side: BorderSide(color: metaColor.withValues(alpha: 0.4)),
      textStyle: theme.textTheme.labelMedium,
    );

    final compactTextStyle = TextButton.styleFrom(
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      minimumSize: const Size(0, 30),
      textStyle: theme.textTheme.labelMedium,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isFailed)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: Divider(
              height: 1,
              thickness: 0.6,
              color: metaColor.withValues(alpha: 0.25),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(12, isFailed ? 2 : 0, 10, 8),
          child: Column(
            crossAxisAlignment:
                isFailed ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: isFailed
                    ? MainAxisAlignment.spaceBetween
                    : MainAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (message.status == MessageSendStatus.sending)
                          SizedBox(
                            width: 11,
                            height: 11,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.6,
                              color: metaColor,
                            ),
                          )
                        else if (isFailed)
                          Icon(
                            Icons.error_outline,
                            size: 14,
                            color: statusColor,
                          )
                        else
                          Icon(Icons.done, size: 14, color: metaColor),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            statusText,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: statusColor,
                              fontWeight: isFailed ? FontWeight.w600 : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (timeText.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      timeText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        color: metaColor,
                      ),
                    ),
                  ],
                ],
              ),
              if (isFailed) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (onRetry != null)
                      OutlinedButton.icon(
                        style: compactOutlinedStyle,
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh, size: 15),
                        label: Text(l10n.retryButton),
                      ),
                    if (onReturnToEditor != null)
                      TextButton.icon(
                        style: compactTextStyle,
                        onPressed: onReturnToEditor,
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: Text(l10n.returnToEditorButton),
                      ),
                    if (onDismiss != null)
                      TextButton.icon(
                        style: compactTextStyle,
                        onPressed: onDismiss,
                        icon: const Icon(Icons.delete_outline, size: 15),
                        label: Text(l10n.removeFailedMessageButton),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime? time) {
    if (time == null) return '';
    final local = time.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}
