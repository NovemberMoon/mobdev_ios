import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/channels_controller.dart';
import '../controllers/chat_controller.dart';
import '../l10n/error_localizer.dart';
import '../l10n/l10n.dart';
import 'status_placeholder.dart';

class ChannelsPanel extends StatelessWidget {
  static const List<Color> _avatarPalette = [
    Colors.indigo,
    Colors.teal,
    Colors.deepOrange,
    Colors.blue,
    Colors.purple,
    Colors.green,
  ];

  final bool highlightSelected;

  const ChannelsPanel({
    super.key,
    required this.highlightSelected,
  });

  Color _avatarColorFor(String channel) {
    return _avatarPalette[channel.hashCode.abs() % _avatarPalette.length];
  }

  String _initialFor(String channel) {
    final clean = channel.replaceFirst(RegExp(r'@channel$'), '').trim();
    if (clean.isEmpty) return '#';
    return String.fromCharCode(clean.runes.first).toUpperCase();
  }

  Future<void> _showCreateChannelDialog(BuildContext context) async {
    final channelsController = context.read<ChannelsController>();
    final chatController = context.read<ChatController>();

    final rawName = await showDialog<String>(
      context: context,
      builder: (_) => const _CreateChannelDialog(),
    );

    if (rawName == null || rawName.isEmpty) return;

    final fullChannel = channelsController.ensureChannel(rawName);
    await chatController.selectChannel(fullChannel);
  }

  @override
  Widget build(BuildContext context) {
    final channelsController = context.watch<ChannelsController>();
    final selectedChannel = context.select<ChatController, String?>(
      (chat) => chat.selectedChannel,
    );
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final toolbarHeight =
        MediaQuery.sizeOf(context).height < 500 ? 48.0 : kToolbarHeight;

    return Column(
      children: [
        AppBar(
          toolbarHeight: toolbarHeight,
          automaticallyImplyLeading: false,
          title: Text(l10n.chatsTitle),
          actions: [
            IconButton(
              tooltip: l10n.newChannelTooltip,
              onPressed: () => _showCreateChannelDialog(context),
              icon: const Icon(Icons.add),
            ),
            IconButton(
              tooltip: l10n.refreshTooltip,
              onPressed: channelsController.isRefreshing
                  ? null
                  : () => context.read<ChannelsController>().refreshChannels(),
              icon: channelsController.isRefreshing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: l10n.logoutTooltip,
              onPressed: () => context.read<AuthController>().logout(),
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        Expanded(
          child: _buildBody(
            context,
            channelsController,
            selectedChannel,
            colors,
            l10n,
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    ChannelsController controller,
    String? selectedChannel,
    ColorScheme colors,
    AppLocalizations l10n,
  ) {
    if (controller.isLoading && controller.channels.isEmpty) {
      return Center(
        child: Semantics(
          label: l10n.loadingLabel,
          child: const CircularProgressIndicator(),
        ),
      );
    }

    if (controller.error != null && controller.channels.isEmpty) {
      return StatusPlaceholder(
        icon: Icons.cloud_off_outlined,
        message:
            '${l10n.chatsLoadError}\n${localizeApiError(l10n, controller.error!)}',
        actionLabel: l10n.retryButton,
        onAction: () =>
            context.read<ChannelsController>().loadChannels(forceRefresh: true),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<ChannelsController>().refreshChannels(),
      child: controller.channels.isEmpty
          ? LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: StatusPlaceholder(
                      icon: Icons.forum_outlined,
                      message: l10n.chatsEmpty,
                    ),
                  ),
                );
              },
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: controller.channels.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final channel = controller.channels[index];
                final isSelected =
                    highlightSelected && channel == selectedChannel;

                return ListTile(
                  selected: isSelected,
                  selectedTileColor: colors.secondaryContainer,
                  leading: CircleAvatar(
                    backgroundColor: _avatarColorFor(channel),
                    foregroundColor: Colors.white,
                    child: Text(
                      _initialFor(channel),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  title: Text(
                    channel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    context.read<ChatController>().selectChannel(channel);
                  },
                );
              },
            ),
    );
  }
}

class _CreateChannelDialog extends StatefulWidget {
  const _CreateChannelDialog();

  @override
  State<_CreateChannelDialog> createState() => _CreateChannelDialogState();
}

class _CreateChannelDialogState extends State<_CreateChannelDialog> {
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isNotEmpty) {
      Navigator.of(context).pop(trimmed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AlertDialog(
      scrollable: true,
      title: Text(l10n.newChannelTitle),
      content: TextField(
        controller: _nameController,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: l10n.newChannelHint,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.createButton),
        ),
      ],
    );
  }
}
