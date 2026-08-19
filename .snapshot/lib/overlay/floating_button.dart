import 'package:flutter/material.dart';
import '../main.dart' show navigatorKey;
import '../screens/canvas_screen.dart';

class FloatingBubble extends StatefulWidget {
  const FloatingBubble({super.key});

  @override
  State<FloatingBubble> createState() => _FloatingBubbleState();
}

class _FloatingBubbleState extends State<FloatingBubble>
    with SingleTickerProviderStateMixin {
  Offset _position = const Offset(20, 120);
  bool _dragging = false;
  bool _canvasOpen = false;
  late final AnimationController _glowController;
  late final Animation<double> _glowAnim;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _glowAnim = Tween<double>(begin: 6, end: 16).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  Future<void> _onTap() async {
    if (_canvasOpen) return;
    setState(() => _canvasOpen = true);

    await navigatorKey.currentState?.push(
      PageRouteBuilder(
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.black54,
        pageBuilder: (ctx, anim1, anim2) => const CanvasScreen(),
        transitionsBuilder: (ctx, anim, secondAnim, child) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.1),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
            child: child,
          ),
        ),
      ),
    );

    if (mounted) setState(() => _canvasOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    _position = Offset(
      _position.dx.clamp(0, size.width - 60),
      _position.dy.clamp(0, size.height - 60),
    );

    return Positioned(
      left: _position.dx,
      top: _position.dy,
      child: GestureDetector(
        onPanStart: (_) => setState(() => _dragging = true),
        onPanUpdate: (d) => setState(() => _position += d.delta),
        onPanEnd: (_) => setState(() => _dragging = false),
        onTap: _onTap,
        child: AnimatedBuilder(
          animation: _glowAnim,
          builder: (ctx, child) => AnimatedOpacity(
            opacity: _canvasOpen ? 0.4 : 1.0,
            duration: const Duration(milliseconds: 300),
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF00897B),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF26A69A).withValues(
                      alpha: _dragging ? 0.9 : 0.6,
                    ),
                    blurRadius: _dragging ? 20 : _glowAnim.value,
                    spreadRadius: _dragging ? 6 : 2,
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'B',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
