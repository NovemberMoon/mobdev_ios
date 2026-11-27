import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

class FullScreenImageScreen extends StatefulWidget {
  final String imageUrl;
  final Map<String, String>? headers;
  final VoidCallback onClose;

  const FullScreenImageScreen({
    super.key,
    required this.imageUrl,
    required this.onClose,
    this.headers,
  });

  @override
  State<FullScreenImageScreen> createState() => _FullScreenImageScreenState();
}

class _FullScreenImageScreenState extends State<FullScreenImageScreen> {
  int _reloadCounter = 0;

  Future<void> _retryLoad() async {
    await NetworkImage(widget.imageUrl, headers: widget.headers).evict();
    if (!mounted) return;
    setState(() {
      _reloadCounter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: Text(l10n.imageFullScreenTitle),
        leading: IconButton(
          tooltip: l10n.closeButtonTooltip,
          onPressed: widget.onClose,
          icon: const Icon(Icons.close),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.0,
            child: Image.network(
              widget.imageUrl,
              key: ValueKey('${widget.imageUrl}#$_reloadCounter'),
              headers: widget.headers,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                final total = progress.expectedTotalBytes;
                final value = total != null && total > 0
                    ? progress.cumulativeBytesLoaded / total
                    : null;
                return Center(
                  child: Semantics(
                    label: l10n.loadingLabel,
                    child: CircularProgressIndicator(
                      value: value,
                      color: Colors.white,
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.broken_image_outlined,
                          size: 48,
                          color: Colors.white70,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.imageLoadError,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.tonal(
                          onPressed: _retryLoad,
                          child: Text(l10n.retryButton),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
