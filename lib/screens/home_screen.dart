import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/channels_controller.dart';
import '../controllers/chat_controller.dart';
import '../l10n/error_localizer.dart';
import '../l10n/l10n.dart';
import '../widgets/channels_panel.dart';
import '../widgets/messages_panel.dart';
import '../widgets/status_placeholder.dart';
import 'full_screen_image_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const double _wideBreakpoint = 600;

  late final ChannelsController _channelsController;
  late final ChatController _chatController;

  @override
  void initState() {
    super.initState();
    _channelsController = context.read<ChannelsController>();
    _chatController = context.read<ChatController>();
    _channelsController.addListener(_handleRefreshErrors);
    _chatController.addListener(_handleRefreshErrors);
  }

  void _handleRefreshErrors() {
    if (!mounted) return;

    final channelsError = _channelsController.refreshError;
    if (channelsError != null) {
      _channelsController.clearRefreshError();
      _showSnackBar(localizeApiError(context.l10n, channelsError));
    }

    final chatError = _chatController.refreshError;
    if (chatError != null) {
      _chatController.clearRefreshError();
      _showSnackBar(
        '${context.l10n.messagesRefreshError}: '
        '${localizeApiError(context.l10n, chatError)}',
      );
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _channelsController.removeListener(_handleRefreshErrors);
    _chatController.removeListener(_handleRefreshErrors);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatController = context.watch<ChatController>();
    final token = context.select<AuthController, String?>(
      (auth) => auth.session?.token,
    );
    final openedImage = chatController.openedImageLink;
    final selectedChannel = chatController.selectedChannel;
    final hasOpenedImage = openedImage != null;
    final canPop = !hasOpenedImage && selectedChannel == null;

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (chatController.openedImageLink != null) {
          chatController.closeImage();
        } else if (chatController.selectedChannel != null) {
          chatController.closeSelectedChannel();
        }
      },
      child: Stack(
        children: [
          Visibility(
            visible: !hasOpenedImage,
            maintainState: true,
            child: Scaffold(
              body: SafeArea(
                top: false,
                bottom: false,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= _wideBreakpoint;
                    if (isWide) {
                      return _buildWideLayout(context, selectedChannel);
                    }
                    return _buildCompactLayout(selectedChannel);
                  },
                ),
              ),
            ),
          ),
          if (hasOpenedImage)
            FullScreenImageScreen(
              imageUrl: chatController.fullImageUrl(openedImage),
              headers: token != null
                  ? <String, String>{'X-Auth-Token': token}
                  : null,
              onClose: chatController.closeImage,
            ),
        ],
      ),
    );
  }

  Widget _buildCompactLayout(String? selectedChannel) {
    if (selectedChannel == null) {
      return const ChannelsPanel(highlightSelected: false);
    }
    return MessagesPanel(channel: selectedChannel, showBackButton: true);
  }

  Widget _buildWideLayout(BuildContext context, String? selectedChannel) {
    final l10n = context.l10n;

    return Row(
      children: [
        const SizedBox(
          width: 300,
          child: ChannelsPanel(highlightSelected: true),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: selectedChannel == null
              ? StatusPlaceholder(
                  icon: Icons.chat_outlined,
                  message: l10n.selectChatPrompt,
                )
              : MessagesPanel(channel: selectedChannel, showBackButton: false),
        ),
      ],
    );
  }
}
