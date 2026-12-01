import 'dart:ui';

/// Colour tokens from implementation.md §3.2.
abstract final class Palette {
  static const Color bgTop = Color(0xFF1A0F3D);
  static const Color bgBottom = Color(0xFF05030D);
  static const Color text = Color(0xD9D9D2F5); // #D9D2F5 @ 85%
  static const Color glass = Color(0x17FFFFFF); // white @ 9%
  static const Color glassBorder = Color(0x29FFFFFF); // white @ 16%
  static const Color orangePill = Color(0xFFFF9F1C);
  static const Color hot = Color(0xFFFF2A55);
  static const Color winner = Color(0xFFFF1744);
  static const Color shock = Color(0xFFFF4D6D);

  static const List<Color> finger = <Color>[
    Color(0xFFFF9F1C), // 0 Amber
    Color(0xFFFF2FA3), // 1 Hot pink
    Color(0xFFA45CFF), // 2 Violet
    Color(0xFF2F8BFF), // 3 Electric blue
    Color(0xFF25D9FF), // 4 Cyan
    Color(0xFFFFC7A8), // 5 Peach
    Color(0xFF5DFF9A), // 6 Mint
    Color(0xFFFFE14D), // 7 Lemon
    Color(0xFFFF6B6B), // 8 Coral
    Color(0xFFC0FF3D), // 9 Lime
  ];
}
