import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/chat_controller.dart';
import '../controllers/composer_controller.dart';
import '../l10n/error_localizer.dart';
import '../l10n/l10n.dart';
import '../models/chat_message.dart';
import 'message_bubble.dart';
import 'message_composer.dart';
import 'status_placeholder.dart';

class MessagesPanel extends StatefulWidget {
  final String channel;
  final bool showBackButton;

  const MessagesPanel({
    super.key,
    required this.channel,
    required this.showBackButton,
  });

  @override
  State<MessagesPanel> createState() => _MessagesPanelState();
}

class _MessagesPanelState extends State<MessagesPanel> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    final initialOffset =
        context.read<ChatController>().scrollOffsetFor(widget.channel);
    _scrollController = ScrollController(initialScrollOffset: initialOffset);
  }

  @override
  void didUpdateWidget(covariant MessagesPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channel != widget.channel) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        final target =
            context.read<ChatController>().scrollOffsetFor(widget.channel);
        final maxExtent = _scrollController.position.maxScrollExtent;
        _scrollController.jumpTo(target.clamp(0.0, maxExtent));
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    final metrics = notification.metrics;
    final chatController = context.read<ChatController>();
    chatController.saveScrollOffset(widget.channel, metrics.pixels);

    if (notification is ScrollUpdateNotification &&
        metrics.maxScrollExtent > 0 &&
        metrics.pixels >= metrics.maxScrollExtent - 200) {
      chatController.loadMoreMessages();
    }

    return false;
  }

  Future<void> _handleRetryTap(ChatMessage message) async {
    final composer = context.read<ComposerController>();
    final chatController = context.read<ChatController>();

    if (message.uncertainDelivery) {
      final l10n = context.l10n;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(l10n.retryWarningTitle),
            content: Text(l10n.retryWarningBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancelButton),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.retryWarningConfirm),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !mounted) return;
    }

    final sent = await composer.retryMessage(widget.channel, message.localKey);
    if (sent && message.hasLocalImage && mounted) {
      await chatController.refreshMessages(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatController>();
    final composer = context.watch<ComposerController>();
    final session =
        context.select<AuthController, ({String? user, String? token})>(
      (auth) => (user: auth.session?.username, token: auth.session?.token),
    );
    final l10n = context.l10n;
    final toolbarHeight =
        MediaQuery.sizeOf(context).height < 500 ? 48.0 : kToolbarHeight;

    final localMessages = composer.localMessagesFor(
      widget.channel,
      syncedServerIds: chat.syncedServerIds,
    );
    final allMessages = <ChatMessage>[...localMessages, ...chat.messages];
    final imageHeaders = session.token != null
        ? <String, String>{'X-Auth-Token': session.token!}
        : null;

    return Column(
      children: [
        AppBar(
          toolbarHeight: toolbarHeight,
          automaticallyImplyLeading: false,
          leading: widget.showBackButton
              ? IconButton(
                  tooltip: l10n.backToChatsTooltip,
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    context.read<ChatController>().closeSelectedChannel();
                  },
                  icon: const Icon(Icons.arrow_back),
                )
              : null,
          title: Text(
            widget.channel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: l10n.refreshTooltip,
              onPressed: chat.isRefreshing
                  ? null
                  : () => context.read<ChatController>().refreshMessages(),
              icon: chat.isRefreshing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
            ),
          ],
        ),
        if (chat.isRefreshing) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: _buildMessagesBody(
            context,
            chat,
            allMessages,
            session.user,
            imageHeaders,
            l10n,
          ),
        ),
        MessageComposer(channel: widget.channel),
      ],
    );
  }

  Widget _buildMessagesBody(
    BuildContext context,
    ChatController chat,
    List<ChatMessage> allMessages,
    String? currentUsername,
    Map<String, String>? imageHeaders,
    AppLocalizations l10n,
  ) {
    if (chat.isLoading && allMessages.isEmpty) {
      return Center(
        child: Semantics(
          label: l10n.loadingLabel,
          child: const CircularProgressIndicator(),
        ),
      );
    }

    if (chat.error != null && allMessages.isEmpty) {
      return StatusPlaceholder(
        icon: Icons.cloud_off_outlined,
        message:
            '${l10n.messagesLoadError}\n${localizeApiError(l10n, chat.error!)}',
        actionLabel: l10n.retryButton,
        onAction: () => context.read<ChatController>().retryLoadMessages(),
      );
    }

    if (allMessages.isEmpty) {
      return StatusPlaceholder(
        icon: Icons.chat_bubble_outline,
        message: l10n.messagesEmpty,
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: _handleScrollNotification,
      child: ListView.builder(
        controller: _scrollController,
        reverse: true,
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: allMessages.length + 1,
        itemBuilder: (context, index) {
          if (index == allMessages.length) {
            return _buildHistoryFooter(context, chat, l10n);
          }

          final message = allMessages[index];
          final olderMessage =
              index + 1 < allMessages.length ? allMessages[index + 1] : null;
          final showDateHeader = _shouldShowDateHeader(message, olderMessage);
          final isOwn =
              currentUsername != null && message.from == currentUsername;
          final thumbUrl = message.hasServerImage
              ? chat.thumbnailUrl(message.imageLink!)
              : null;

          final bubble = MessageBubble(
            key: ValueKey(message.localKey),
            message: message,
            isOwn: isOwn,
            thumbnailUrl: thumbUrl,
            imageHeaders: imageHeaders,
            onImageTap: message.hasServerImage
                ? () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    context
                        .read<ChatController>()
                        .openImage(message.imageLink!);
                  }
                : null,
            onRetry: message.status == MessageSendStatus.unconfirmed
                ? () => _handleRetryTap(message)
                : null,
            onReturnToEditor: message.status == MessageSendStatus.unconfirmed &&
                    message.isText
                ? () => context
                    .read<ComposerController>()
                    .returnToEditor(widget.channel, message.localKey)
                : null,
            onDismiss: message.status == MessageSendStatus.unconfirmed &&
                    !message.isText
                ? () => context
                    .read<ComposerController>()
                    .dismissLocalMessage(widget.channel, message.localKey)
                : null,
          );

          if (!showDateHeader || message.time == null) return bubble;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDateChip(context, message.time!, l10n),
              bubble,
            ],
          );
        },
      ),
    );
  }

  bool _shouldShowDateHeader(ChatMessage current, ChatMessage? older) {
    final currentTime = current.time?.toLocal();
    if (currentTime == null) return false;
    final olderTime = older?.time?.toLocal();
    if (olderTime == null) return true;

    return currentTime.year != olderTime.year ||
        currentTime.month != olderTime.month ||
        currentTime.day != olderTime.day;
  }

  Widget _buildDateChip(
    BuildContext context,
    DateTime time,
    AppLocalizations l10n,
  ) {
    final local = time.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDay = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(messageDay).inDays;

    final String label;
    if (diffDays == 0) {
      label = l10n.dateToday;
    } else if (diffDays == 1) {
      label = l10n.dateYesterday;
    } else {
      final dd = local.day.toString().padLeft(2, '0');
      final mm = local.month.toString().padLeft(2, '0');
      label = local.year == now.year ? '$dd.$mm' : '$dd.$mm.${local.year}';
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryFooter(
    BuildContext context,
    ChatController chat,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (chat.isLoadingMore) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l10n.messagesLoadingMore,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (chat.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              '${l10n.messagesLoadMoreError}: '
              '${localizeApiError(l10n, chat.loadMoreError!)}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () =>
                  context.read<ChatController>().loadMoreMessages(),
              child: Text(l10n.retryButton),
            ),
          ],
        ),
      );
    }

    if (chat.hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: TextButton(
            onPressed: () => context.read<ChatController>().loadMoreMessages(),
            child: Text(l10n.messagesLoadMoreButton),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Center(
        child: Text(
          l10n.messagesStartOfHistory,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
