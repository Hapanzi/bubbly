import 'package:flutter/material.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;

class TextFormatting {
  final bool bold;
  final bool italic;
  final double fontSize;
  final String fontFamily;
  final Color textColor;

  const TextFormatting({
    this.bold = false,
    this.italic = false,
    this.fontSize = 32,
    this.fontFamily = 'Roboto',
    this.textColor = Colors.white,
  });

  TextFormatting copyWith({
    bool? bold,
    bool? italic,
    double? fontSize,
    String? fontFamily,
    Color? textColor,
  }) =>
      TextFormatting(
        bold: bold ?? this.bold,
        italic: italic ?? this.italic,
        fontSize: fontSize ?? this.fontSize,
        fontFamily: fontFamily ?? this.fontFamily,
        textColor: textColor ?? this.textColor,
      );

  TextStyle get textStyle => GoogleFonts.getFont(
        fontFamily,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        fontSize: fontSize,
        color: textColor,
        shadows: [
          Shadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 4),
        ],
      );
}

const _fonts = [
  'Roboto',
  'Poppins',
  'Montserrat',
  'Playfair Display',
  'Dancing Script',
  'Lobster',
  'Oswald',
  'Lato',
];

const _textColors = [
  Colors.white,
  Colors.black,
  Colors.yellow,
  Colors.red,
  Colors.cyan,
  Colors.orange,
  Colors.pink,
  Colors.green,
];

class TextToolbar extends StatefulWidget {
  final TextFormatting formatting;
  final ValueChanged<TextFormatting> onChanged;
  final TextEditingController textController;

  const TextToolbar({
    super.key,
    required this.formatting,
    required this.onChanged,
    required this.textController,
  });

  @override
  State<TextToolbar> createState() => _TextToolbarState();
}

class _TextToolbarState extends State<TextToolbar> {
  bool _showEmoji = false;
  bool _showFonts = false;
  bool _showColors = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black87,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_showEmoji) _buildEmojiPicker(),
          if (_showFonts) _buildFontPicker(),
          if (_showColors) _buildColorPicker(),
          _buildMainRow(),
        ],
      ),
    );
  }

  Widget _buildMainRow() {
    final f = widget.formatting;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          _ToolBtn(
            label: 'B',
            active: f.bold,
            bold: true,
            onTap: () => widget.onChanged(f.copyWith(bold: !f.bold)),
          ),
          const SizedBox(width: 6),
          _ToolBtn(
            label: 'I',
            active: f.italic,
            italic: true,
            onTap: () => widget.onChanged(f.copyWith(italic: !f.italic)),
          ),
          const SizedBox(width: 6),
          _ToolBtn(
            label: 'A−',
            onTap: () => widget.onChanged(
                f.copyWith(fontSize: (f.fontSize - 2).clamp(10, 80))),
          ),
          const SizedBox(width: 4),
          Text(
            f.fontSize.toInt().toString(),
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          const SizedBox(width: 4),
          _ToolBtn(
            label: 'A+',
            onTap: () => widget.onChanged(
                f.copyWith(fontSize: (f.fontSize + 2).clamp(10, 80))),
          ),
          const SizedBox(width: 6),
          _ToolBtn(
            label: 'Aa',
            active: _showFonts,
            onTap: () => setState(() {
              _showFonts = !_showFonts;
              if (_showFonts) {
                _showEmoji = false;
                _showColors = false;
              }
            }),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => setState(() {
              _showColors = !_showColors;
              if (_showColors) {
                _showEmoji = false;
                _showFonts = false;
              }
            }),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: f.textColor,
                border: Border.all(
                  color: _showColors ? Colors.teal : Colors.white54,
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _ToolBtn(
            label: '😊',
            active: _showEmoji,
            onTap: () => setState(() {
              _showEmoji = !_showEmoji;
              if (_showEmoji) {
                _showFonts = false;
                _showColors = false;
              }
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildFontPicker() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        itemCount: _fonts.length,
        separatorBuilder: (_, idx) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final font = _fonts[i];
          final selected = widget.formatting.fontFamily == font;
          return GestureDetector(
            onTap: () {
              widget.onChanged(widget.formatting.copyWith(fontFamily: font));
              setState(() => _showFonts = false);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? Colors.teal : Colors.white12,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                font,
                style: GoogleFonts.getFont(font,
                    color: Colors.white, fontSize: 14),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildColorPicker() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: _textColors.map((c) {
          final selected = widget.formatting.textColor.toARGB32() == c.toARGB32();
          return GestureDetector(
            onTap: () {
              widget.onChanged(widget.formatting.copyWith(textColor: c));
              setState(() => _showColors = false);
            },
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c,
                border: Border.all(
                  color: selected ? Colors.teal : Colors.white38,
                  width: selected ? 3 : 1,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmojiPicker() {
    return SizedBox(
      height: 250,
      child: EmojiPicker(
        onEmojiSelected: (_, emoji) {
          final ctrl = widget.textController;
          final text = ctrl.text;
          final sel = ctrl.selection;
          final newText =
              text.replaceRange(sel.start, sel.end, emoji.emoji);
          ctrl.value = TextEditingValue(
            text: newText,
            selection:
                TextSelection.collapsed(offset: sel.start + emoji.emoji.length),
          );
        },
        config: const Config(
          height: 250,
          emojiViewConfig: EmojiViewConfig(columns: 8),
          categoryViewConfig: CategoryViewConfig(
            initCategory: Category.SMILEYS,
          ),
        ),
      ),
    );
  }
}

class _ToolBtn extends StatelessWidget {
  final String label;
  final bool active;
  final bool bold;
  final bool italic;
  final VoidCallback onTap;

  const _ToolBtn({
    required this.label,
    this.active = false,
    this.bold = false,
    this.italic = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? Colors.teal : Colors.white12,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
