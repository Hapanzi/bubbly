import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../services/ad_service.dart';
import '../widgets/color_slider.dart';
import '../widgets/text_toolbar.dart';

class CanvasScreen extends StatefulWidget {
  /// Called when the screen should close. If null, uses Navigator.pop().
  final VoidCallback? onClose;

  const CanvasScreen({super.key, this.onClose});

  @override
  State<CanvasScreen> createState() => _CanvasScreenState();
}

class _CanvasScreenState extends State<CanvasScreen> {
  final _screenshotController = ScreenshotController();
  final _textController = TextEditingController();
  final _adService = AdService();
  final _focusNode = FocusNode();

  Color _bgColor = const Color(0xFF00897B);
  TextFormatting _formatting = const TextFormatting();
  bool _isWriting = false;
  bool _sharing = false;

  static const _bannerHeight = 50.0;
  static const _bottomBarHeight = 60.0;

  @override
  void initState() {
    super.initState();
    _textController.addListener(() => setState(() {}));
    _adService.addListener(_onAdUpdate);
  }

  void _onAdUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _adService.removeListener(_onAdUpdate);
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ── Share ────────────────────────────────────────────────────────────────

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);

    try {
      final bytes = await _screenshotController.capture(pixelRatio: 3);
      if (bytes == null) return;

      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/bubbly_share.png');
      await file.writeAsBytes(bytes);

      final shouldPromptRewarded = await _adService.onShare();

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Made with Bubbly ✨',
      );

      if (mounted && shouldPromptRewarded && _adService.isRewardedReady) {
        _showRewardedDialog();
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _showRewardedDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF004D40),
        title: const Text('Pause Ads?',
            style: TextStyle(color: Colors.white)),
        content: Text(
          'Watch a short ad to pause all ads for ${_adService.pauseMinutes} minutes.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No thanks',
                style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
            onPressed: () {
              Navigator.pop(context);
              _adService.showRewarded(
                onRewarded: () {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Ads paused for ${_adService.pauseMinutes} min!'),
                        backgroundColor: Colors.teal,
                      ),
                    );
                    setState(() {});
                  }
                },
              );
            },
            child: const Text('Watch Ad'),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final bottomPad = _adService.isBannerReady ? _bannerHeight : 0.0;
    final hasText = _textController.text.isNotEmpty;

    return Scaffold(
      // Semi-transparent backdrop — the card sits on top of this.
      backgroundColor: Colors.black54,
      body: Center(
        child: FractionallySizedBox(
          widthFactor: 0.8,
          heightFactor: 0.7,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Material(
              color: Colors.transparent,
              child: Stack(
                children: [
                  // ── Canvas + vertical color slider ──
                  Positioned.fill(
                    top: 48, // below top bar
                    bottom: bottomPad + (_isWriting ? 0 : _bottomBarHeight),
                    child: Row(
                      children: [
                        Expanded(
                          child: Screenshot(
                            controller: _screenshotController,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              color: _bgColor,
                              child: Center(
                                child: hasText
                                    ? Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16),
                                        child: Text(
                                          _textController.text,
                                          style: _formatting.textStyle,
                                          textAlign: TextAlign.center,
                                        ),
                                      )
                                    : Text(
                                        'Tap ✏️ to write',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.3),
                                          fontSize: 16,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        // Vertical color slider on the right
                        if (!_isWriting)
                          Container(
                            width: 48,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 12),
                            color: Colors.black26,
                            child: ColorSlider(
                              vertical: true,
                              color: _bgColor,
                              onChanged: (c) => setState(() => _bgColor = c),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // ── Top bar ──
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: _buildTopBar(),
                  ),

                  // ── Bottom controls ──
                  if (!_isWriting)
                    Positioned(
                      bottom: bottomPad,
                      left: 0,
                      right: 0,
                      child: _buildBottomControls(),
                    ),

                  // ── Text editor ──
                  if (_isWriting)
                    Positioned(
                      bottom: bottomPad,
                      left: 0,
                      right: 0,
                      child: _buildTextEditor(),
                    ),

                  // ── Banner ad ──
                  if (_adService.isBannerReady)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: SizedBox(
                        height: _bannerHeight,
                        child: AdWidget(ad: _adService.bannerAd!),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _reset() {
    setState(() {
      _textController.clear();
      _bgColor = const Color(0xFF00897B);
      _formatting = const TextFormatting();
      _isWriting = false;
      _focusNode.unfocus();
    });
  }

  Widget _buildTopBar() {
    return Container(
      height: 48,
      color: Colors.black54,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          _CircleBtn(
            icon: Icons.close,
            onTap: () => widget.onClose != null
                ? widget.onClose!()
                : Navigator.of(context).pop(),
          ),
          const Spacer(),
          if (_adService.adsArePaused)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Ads paused · ${_adService.pauseRemainingLabel}',
                style:
                    const TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      height: _bottomBarHeight,
      color: Colors.black54,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          _CircleBtn(
            icon: Icons.edit,
            onTap: () {
              setState(() => _isWriting = true);
              _focusNode.requestFocus();
            },
          ),
          const SizedBox(width: 8),
          _CircleBtn(
            icon: Icons.refresh,
            onTap: _reset,
          ),
          const Spacer(),
          _CircleBtn(
            icon: _sharing ? Icons.hourglass_bottom : Icons.share,
            onTap: _sharing ? null : _share,
            highlight: true,
          ),
        ],
      ),
    );
  }

  Widget _buildTextEditor() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: Colors.black87,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => setState(() {
                  _isWriting = false;
                  _focusNode.unfocus();
                }),
                child: const Text('Done',
                    style: TextStyle(color: Colors.teal, fontSize: 15)),
              ),
              GestureDetector(
                onTap: () => setState(() {
                  _textController.clear();
                }),
                child: const Text('Clear',
                    style:
                        TextStyle(color: Colors.white38, fontSize: 13)),
              ),
            ],
          ),
        ),
        TextToolbar(
          formatting: _formatting,
          onChanged: (f) => setState(() => _formatting = f),
          textController: _textController,
        ),
        Container(
          color: Colors.black87,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: TextField(
            controller: _textController,
            focusNode: _focusNode,
            maxLines: 3,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            decoration: const InputDecoration(
              hintText: 'Type your message…',
              hintStyle: TextStyle(color: Colors.white38),
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool highlight;

  const _CircleBtn({required this.icon, this.onTap, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: highlight ? Colors.teal : Colors.black45,
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}
