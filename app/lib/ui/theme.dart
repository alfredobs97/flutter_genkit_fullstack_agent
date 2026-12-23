import 'package:material_ui/material_ui.dart';

import 'layout.dart';
import 'sticker.dart';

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

final lightTheme = _theme(
  _scheme(
    Brightness.light,
    background: const Color(0xFFE6EFFD),
    surface: const Color(0xFFFFFFFF),
    raised: const Color(0xFFD3DFF2),
    text: ink,
    muted: const Color(0xFF515763),
    outline: ink,
    shadow: const Color(0xFF8D99AD),
    error: const Color(0xFFA8201A),
  ),
);

final darkTheme = _theme(
  _scheme(
    Brightness.dark,
    background: const Color(0xFF111724),
    surface: const Color(0xFF20252E),
    raised: const Color(0xFF2D333E),
    text: const Color(0xFFF3F1EC),
    muted: const Color(0xFFB9BEC9),
    outline: const Color(0xFFEDEBE6),
    shadow: const Color(0xFF585D67),
    error: const Color(0xFFFFA796),
  ),
);

ColorScheme _scheme(
  Brightness brightness, {
  required Color background,
  required Color surface,
  required Color raised,
  required Color text,
  required Color muted,
  required Color outline,
  required Color shadow,
  required Color error,
}) => ColorScheme(
  brightness: brightness,
  primary: Pastel.amber,
  onPrimary: ink,
  primaryContainer: Pastel.butter,
  onPrimaryContainer: ink,
  secondary: Pastel.sky,
  onSecondary: ink,
  secondaryContainer: Pastel.sky,
  onSecondaryContainer: ink,
  tertiary: Pastel.mint,
  onTertiary: ink,
  tertiaryContainer: Pastel.mint,
  onTertiaryContainer: ink,
  error: error,
  onError: background,
  errorContainer: Pastel.salmon,
  onErrorContainer: ink,
  surface: background,
  onSurface: text,
  onSurfaceVariant: muted,
  surfaceContainerLowest: surface,
  surfaceContainerLow: surface,
  surfaceContainer: surface,
  surfaceContainerHigh: raised,
  surfaceContainerHighest: raised,
  outline: outline,
  outlineVariant: muted,
  // The solid shadow of a [Sticker].
  shadow: shadow,
  surfaceTint: Colors.transparent,
);

/// For dates, times and counters.
TextStyle mono(double size) => TextStyle(
  fontFamily: 'DM Mono',
  fontSize: size,
  height: 1.35,
  fontWeight: FontWeight.w500,
);

ThemeData _theme(ColorScheme colors) {
  TextStyle sans(double size, double line, FontWeight weight) => TextStyle(
    fontFamily: 'Figtree',
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    letterSpacing: 0,
  );
  final text = TextTheme(
    headlineMedium: sans(30, 34, FontWeight.w800),
    headlineSmall: sans(24, 28, FontWeight.w800),
    titleLarge: sans(24, 28, FontWeight.w800),
    titleMedium: sans(18, 23, FontWeight.w700),
    titleSmall: sans(15, 18, FontWeight.w700),
    bodyLarge: sans(16, 24, FontWeight.w400),
    bodyMedium: sans(14, 20, FontWeight.w500),
    labelLarge: sans(15, 20, FontWeight.w700),
    labelMedium: sans(12, 15, FontWeight.w700),
  );
  final side = BorderSide(color: colors.outline, width: 2);
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(24),
    borderSide: side,
  );
  RoundedRectangleBorder rounded(double radius) => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
    side: side,
  );
  final button = stickerButton(colors);

  return ThemeData(
    colorScheme: colors,
    fontFamily: 'Figtree',
    textTheme: text,
    focusColor: colors.onSurface.withAlpha(50),
    dividerTheme: DividerThemeData(
      color: colors.outline,
      thickness: 2,
      space: 2,
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button.copyWith(
        backgroundColor: WidgetStatePropertyAll(colors.surfaceContainer),
        foregroundColor: WidgetStatePropertyAll(colors.onSurface),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colors.onSurface,
        minimumSize: const Size(48, 48),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: colors.onSurface),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.surfaceContainer,
      floatingLabelStyle: TextStyle(color: colors.onSurface),
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(borderSide: side.copyWith(width: 4)),
    ),
    dialogTheme: DialogThemeData(shape: rounded(28), elevation: 0),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceContainer,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        side: side,
      ),
      constraints: const BoxConstraints(maxWidth: 640),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(rounded(16)),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: colors.surface,
      indicatorColor: Pastel.butter,
      indicatorShape: StadiumBorder(side: side),
      selectedIconTheme: const IconThemeData(color: ink),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbVisibility: WidgetStatePropertyAll(!isTouchPlatform),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: Pastel.butter,
      contentTextStyle: text.bodyMedium?.copyWith(color: ink),
      shape: rounded(16),
    ),
  );
}
