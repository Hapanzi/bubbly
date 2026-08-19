import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../services/ad_service.dart';
import '../widgets/color_slider.dart';
import '../widgets/text_toolbar.dart';

class CanvasScreen extends StatefulWidget {
  /// When true the close button shows a "Stop Bubbly?" confirmation and
  /// calls stopBubbleService before exiting. Used by CanvasActivity.
  final bool stopOnClose;

  const CanvasScreen({super.key, this.stopOnClose = false});

  @override
  State<CanvasScreen> createState() => _CanvasScreenState();
}

class _CanvasScreenState extends State<CanvasScreen> {
  static const _channel = MethodChannel('com.example.bubbly/app');

  final _screenshotController = ScreenshotController();
  final _textController = TextEditingController();
  final _adService = AdService();
  final _focusNode = FocusNode();

  Color _bgColor = const Color(0xFF00897B);
  double _shade = 0.5; // 0 = black, 0.5 = pure hue, 1 = white
  TextFormatting _formatting = const TextFormatting();
  bool _isWriting = false;
  bool _sharing = false;

  Color get _effectiveColor {
    if (_shade < 0.5) return Color.lerp(Colors.black, _bgColor, _shade * 2)!;
    if (_shade > 0.5) return Color.lerp(_bgColor, Colors.white, (_shade - 0.5) * 2)!;
    return _bgColor;
  }

  static const _bannerHeight = 50.0;
  static const _bottomBarHeight = 60.0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _textController.addListener(() => setState(() {}));
    _adService.addListener(_onAdUpdate);
  }

  void _onAdUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _adService.removeListener(_onAdUpdate);
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ── Close ─────────────────────────────────────────────────────────────────

  void _onCloseTap() {
    if (widget.stopOnClose) {
      _confirmStop();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _confirmStop() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A2A2E),
        title: const Text('Stop Bubbly?',
            style: TextStyle(color: Colors.white)),
        content: const Text(
          'The floating bubble will be removed.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
            onPressed: () async {
              Navigator.pop(context);
              await _channel.invokeMethod('stopBubbleService');
              await SystemNavigator.pop();
            },
            child: const Text('Stop',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── Share ─────────────────────────────────────────────────────────────────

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
      backgroundColor: const Color(0xFF0D1B1E),
      body: Stack(
        children: [
          // ── Canvas + sliders ──
          Positioned.fill(
            top: 48,
            bottom: bottomPad + (_isWriting ? 0 : _bottomBarHeight),
            child: Column(
              children: [
                // Horizontal shade/tint slider
                if (!_isWriting) _buildShadeSlider(),
                // Canvas + vertical hue slider
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: Screenshot(
                          controller: _screenshotController,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            color: _effectiveColor,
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
                      if (!_isWriting)
                        Container(
                          width: 36,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 12),
                          color: Colors.black26,
                          child: ColorSlider(
                            vertical: true,
                            size: 28,
                            color: _bgColor,
                            onChanged: (c) => setState(() => _bgColor = c),
                          ),
                        ),
                    ],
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
    );
  }

  void _reset() {
    setState(() {
      _textController.clear();
      _bgColor = const Color(0xFF00897B);
      _shade = 0.5;
      _formatting = const TextFormatting();
      _isWriting = false;
      _focusNode.unfocus();
    });
  }

  Widget _buildShadeSlider() {
    return LayoutBuilder(builder: (_, constraints) {
      final width = constraints.maxWidth;
      return GestureDetector(
        onHorizontalDragUpdate: (d) {
          setState(() =>
              _shade = (d.localPosition.dx / width).clamp(0.0, 1.0));
        },
        onTapDown: (d) {
          setState(() =>
              _shade = (d.localPosition.dx / width).clamp(0.0, 1.0));
        },
        child: SizedBox(
          height: 28,
          width: double.infinity,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.black, _bgColor, Colors.white],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: (_shade * width - 14).clamp(0, width - 28),
                top: 2,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _effectiveColor,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(color: Colors.black45, blurRadius: 4),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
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
            onTap: _onCloseTap,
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
