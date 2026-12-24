import 'package:material_ui/material_ui.dart';

/// Text and outlines on light and pastel surfaces.
const ink = Color(0xFF23262D);

/// Flat fills. They are the same in both themes and always carry [ink].
abstract final class Pastel {
  static const sky = Color(0xFF94C2FA);
  static const salmon = Color(0xFFF4A593);
  static const mint = Color(0xFFA6F5AE);
  static const butter = Color(0xFFFAE096);
  static const pink = Color(0xFFF59BC1);
  static const periwinkle = Color(0xFFB3BCFF);
  static const amber = Color(0xFFF7C752);
  static const grey = Color(0xFFD9DEE8);

  static const rooms = [sky, salmon, mint, pink, periwinkle, butter];
}
