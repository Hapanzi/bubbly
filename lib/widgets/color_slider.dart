import 'package:flutter/material.dart';

class ColorSlider extends StatelessWidget {
  final Color color;
  final ValueChanged<Color> onChanged;
  final bool vertical;
  final double size;

  const ColorSlider({
    super.key,
    required this.color,
    required this.onChanged,
    this.vertical = false,
    this.size = 32,
  });

  static const _gradientColors = [
    Color(0xFFFF0000),
    Color(0xFFFF7F00),
    Color(0xFFFFFF00),
    Color(0xFF00FF00),
    Color(0xFF00FFFF),
    Color(0xFF0000FF),
    Color(0xFF8B00FF),
    Color(0xFFFF00FF),
    Color(0xFFFF0000),
  ];

  double _colorToFraction(Color c) {
    final hsv = HSVColor.fromColor(c);
    return (hsv.hue / 360).clamp(0.0, 1.0);
  }

  Color _fractionToColor(double fraction) {
    return HSVColor.fromAHSV(1, fraction * 360, 1, 1).toColor();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final fraction = _colorToFraction(color);
      final trackLength =
          vertical ? constraints.maxHeight : constraints.maxWidth;
      final thumbOffset = fraction * trackLength;
      final thumbSize = size;
      final trackThickness = size * 0.55;
      final trackInset = (size - trackThickness) / 2;

      return GestureDetector(
        onVerticalDragUpdate: vertical
            ? (d) => _update(d.localPosition.dy, trackLength)
            : null,
        onHorizontalDragUpdate: vertical
            ? null
            : (d) => _update(d.localPosition.dx, trackLength),
        onTapDown: (d) => _update(
          vertical ? d.localPosition.dy : d.localPosition.dx,
          trackLength,
        ),
        child: SizedBox(
          width: vertical ? size : double.infinity,
          height: vertical ? double.infinity : size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Track (narrower than thumb)
              Positioned(
                left: vertical ? trackInset : 0,
                right: vertical ? trackInset : 0,
                top: vertical ? 0 : trackInset,
                bottom: vertical ? 0 : trackInset,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(trackThickness / 2),
                    gradient: LinearGradient(
                      colors: _gradientColors,
                      begin: vertical
                          ? Alignment.topCenter
                          : Alignment.centerLeft,
                      end: vertical
                          ? Alignment.bottomCenter
                          : Alignment.centerRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              // Thumb
              vertical
                  ? Positioned(
                      top: thumbOffset - thumbSize / 2,
                      left: 0,
                      child: _thumb(thumbSize),
                    )
                  : Positioned(
                      left: thumbOffset - thumbSize / 2,
                      top: 0,
                      child: _thumb(thumbSize),
                    ),
            ],
          ),
        ),
      );
    });
  }

  Widget _thumb(double s) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.6),
              blurRadius: 6,
              spreadRadius: 1,
            ),
          ],
        ),
      );

  void _update(double pos, double length) {
    final fraction = (pos / length).clamp(0.0, 1.0);
    onChanged(_fractionToColor(fraction));
  }
}
