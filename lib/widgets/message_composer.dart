import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../controllers/chat_controller.dart';
import '../controllers/composer_controller.dart';
import '../l10n/l10n.dart';

class MessageComposer extends StatefulWidget {
  final String channel;

  const MessageComposer({
    super.key,
    required this.channel,
  });

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  final ImagePicker _imagePicker = ImagePicker();
  late final ComposerController _composerController;
  late final TextEditingController _textController;
  late int _lastSyncedRevision;

  @override
  void initState() {
    super.initState();
    _composerController = context.read<ComposerController>();
    _lastSyncedRevision = _composerController.draftRevision;
    _textController = TextEditingController(
      text: _composerController.draftFor(widget.channel),
    );
    _composerController.addListener(_syncDraftFromController);
  }

  @override
  void didUpdateWidget(covariant MessageComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channel != widget.channel) {
      _lastSyncedRevision = _composerController.draftRevision;
      _applyText(_composerController.draftFor(widget.channel));
    }
  }

  void _syncDraftFromController() {
    if (!mounted) return;
    final currentRevision = _composerController.draftRevision;
    if (currentRevision == _lastSyncedRevision) return;

    _lastSyncedRevision = currentRevision;
    _applyText(_composerController.draftFor(widget.channel));
  }

  void _applyText(String targetText) {
    if (_textController.text == targetText) return;
    _textController.value = TextEditingValue(
      text: targetText,
      selection: TextSelection.collapsed(offset: targetText.length),
    );
  }

  Future<void> _pickAndSendImage() async {
    final l10n = context.l10n;
    final chatController = context.read<ChatController>();

    try {
      final picked = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (picked == null || !mounted) return;

      final sent = await _composerController.sendImage(
        widget.channel,
        picked.path,
      );
      if (sent && mounted) {
        await chatController.refreshMessages(silent: true);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.imagePickError)));
    }
  }

  @override
  void dispose() {
    _composerController.removeListener(_syncDraftFromController);
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final composer = context.watch<ComposerController>();
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final isCompactHeight = MediaQuery.sizeOf(context).height < 500;
    final isSending = composer.isSending(widget.channel);
    final isUploadingImage = composer.isUploadingImage(widget.channel);
    final canSend = composer.canSend(widget.channel);

    return Material(
      color: colors.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                tooltip: l10n.attachImageTooltip,
                onPressed: isUploadingImage ? null : _pickAndSendImage,
                icon: isUploadingImage
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.attach_file),
              ),
              Expanded(
                child: Semantics(
                  label: l10n.messageInputLabel,
                  textField: true,
                  child: TextField(
                    controller: _textController,
                    minLines: 1,
                    maxLines: isCompactHeight ? 2 : 4,
                    textInputAction: TextInputAction.newline,
                    keyboardType: TextInputType.multiline,
                    onChanged: (value) {
                      _composerController.updateDraft(widget.channel, value);
                    },
                    decoration: InputDecoration(
                      hintText: l10n.messageInputHint,
                      filled: true,
                      fillColor: colors.surfaceContainerHighest.withValues(
                        alpha: 0.6,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(22)),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                tooltip: l10n.sendButtonTooltip,
                onPressed: canSend
                    ? () => _composerController.sendMessage(widget.channel)
                    : null,
                icon: isSending
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.onSurfaceVariant,
                        ),
                      )
                    : const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
