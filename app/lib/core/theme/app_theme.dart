import 'package:flutter/material.dart';

/// Spacing steps (N × 4 px).
abstract final class Spacing {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x6 = 24;
  static const double x8 = 32;
}

/// Text buttons that sit inside a row or a comment (Reply, Remove): as wide as their words, not the screen as the
/// theme's text buttons are, and still a 48 dp touch target.
final inlineTextButtonStyle = TextButton.styleFrom(minimumSize: const Size(48, 48));

/// Corner radii. The design is soft: cards and tiles are rounder than inputs.
abstract final class Radii {
  static const double inner = 6;
  static const double element = 10;
  static const double container = 12;
  static const double card = 20;
}

final ThemeData lightTheme = _buildTheme(_lightPalette);
final ThemeData darkTheme = _buildTheme(_darkPalette);

/// Procap indigo colour tokens for one mode (the design prototype's day and night palettes).
class _Palette {
  const _Palette({
    required this.brightness,
    required this.body,
    required this.surface,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.border,
    required this.borderEmphasized,
    required this.controlBorder,
    required this.error,
  });

  final Brightness brightness;
  final Color body;
  final Color surface;

  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color onAccent;

  /// The soft blue behind pills, chips and the selected item.
  final Color accentSoft;
  final Color border;
  final Color borderEmphasized;

  /// Edges of controls people must find (text fields, switches): at least 3:1 against the page (WCAG 1.4.11).
  final Color controlBorder;
  final Color error;
}

/// Light indigo: the create button, Send and highlights on dark surfaces, in both modes.
const procapIce = Color(0xFFB0C8F8);

/// Indigo navy: text and icons on [procapIce], and the credential card.
const procapNavy = Color(0xFF1A2E6A);

/// The lighter blue the credential card glows from at its top corner.
const procapNavyGlow = Color(0xFF4A6AB8);

/// On the navy credential card (profile): the headline line, and the small labels under its figures.
const procapCardHeadline = Color(0xFFC7D8FA);
const procapCardLabel = Color(0xFF7AA0EC);

/// Warm accents that sit beside the blues, for progress and rewards (Levels): gold for progress and points, coral
/// for streaks, green for gains. Bright enough for dark navy; on light surfaces they are fills or icons, not text.
const procapAmber = Color(0xFFF6B93B);
const procapCoral = Color(0xFFFF7B5C);
const procapMint = Color(0xFF3CCB98);
const procapViolet = Color(0xFF9B7BEA);
const procapPink = Color(0xFFF0628A);

/// The night sky over the insights skyline, and the warm light in its windows; the same in day and night.
const procapMidnight = Color(0xFF050B1F);
const procapNightSky = Color(0xFF0E1A40);
const procapWindowLight = Color(0xFFFFD79A);

/// Chart colours on the night cards, checked to stay apart for colour-blind people in this order.
const chartPink = Color(0xFFE8557F);
const chartBlue = Color(0xFF4F80E8);
const chartGreen = Color(0xFF1FA97B);
const chartAmber = Color(0xFFC98500);

/// A liked heart, on posts and comments.
const likeRed = Color(0xFFFF5A5A);

/// A neutral slate for things not unlocked yet, so they read as "not yet" rather than as the brand's blue.
const procapLockedDay = Color(0xFFAEB4C0);

/// Chat bubbles' larger corner; the corner on the sender's side stays small, like a speech tail.
const procapBubbleRadius = 19.0;

/// The floating bottom menu: nearly opaque midnight, the same in day and night.
const procapDock = Color(0xEB0A1A40);

/// Small captions and figures (handles, times, counts). Once a monospace font; now Poppins like all other text. The
/// name stays so the screens using it need no change.
const procapMono = 'Poppins';

/// The indigo design's colours that Material's scheme has no slot for.
@immutable
class ProcapColors extends ThemeExtension<ProcapColors> {
  const ProcapColors({
    required this.tile,
    required this.onTile,
    required this.onTileMuted,
    required this.pin,
    required this.onPin,
    required this.highlight,
  });

  /// Cards on the feed and in lists (Bytes, chats, thoughts): light blue by day, indigo by night.
  final Color tile;
  final Color onTile;
  final Color onTileMuted;

  /// The Drop a byte card: navy by day, light blue by night, and what sits on it.
  final Color pin;
  final Color onPin;

  /// Accent marks: the big quote mark, figures.
  final Color highlight;

  static ProcapColors of(BuildContext context) => Theme.of(context).extension<ProcapColors>()!;

  @override
  ProcapColors copyWith() => this;

  @override
  ProcapColors lerp(ProcapColors? other, double t) => t < 0.5 || other == null ? this : other;
}

const _lightPalette = _Palette(
  brightness: Brightness.light,
  body: Color(0xFFE0ECFF),
  surface: Color(0xFFFFFFFF),
  textPrimary: Color(0xFF0A1A40),
  textSecondary: Color(0xFF3A4F8A),
  // Navy: white text on it, and it on the page, are both far above 4.5:1.
  accent: procapNavy,
  onAccent: Color(0xFFFFFFFF),
  accentSoft: Color(0xFFCFDDFB),
  border: Color(0xFFC3D4F6),
  borderEmphasized: Color(0xFF7AA0EC),
  controlBorder: Color(0xFF3A4F8A),
  error: Color(0xFFC0262C),
);

const _darkPalette = _Palette(
  brightness: Brightness.dark,
  body: Color(0xFF0A1A40),
  surface: procapNavy,
  textPrimary: Color(0xFFE0ECFF),
  textSecondary: Color(0xFF7AA0EC),
  accent: procapIce,
  onAccent: Color(0xFF0A1A40),
  accentSoft: Color(0xFF213A85),
  border: Color(0xFF2848A8),
  borderEmphasized: Color(0xFF4070D8),
  controlBorder: Color(0xFF7AA0EC),
  error: Color(0xFFFFAEA7),
);

const _lightExtras = ProcapColors(
  tile: procapIce,
  onTile: Color(0xFF0A1A40),
  onTileMuted: Color(0xFF2A3F7E),
  pin: procapNavy,
  onPin: procapIce,
  highlight: Color(0xFF7AA0EC),
);

const _darkExtras = ProcapColors(
  tile: procapNavy,
  onTile: Color(0xFFE0ECFF),
  onTileMuted: Color(0xFF7AA0EC),
  pin: procapIce,
  onPin: Color(0xFF0A1A40),
  highlight: Color(0xFF4070D8),
);

ThemeData _buildTheme(_Palette palette) {
  final colorScheme = ColorScheme(
    brightness: palette.brightness,
    primary: palette.accent,
    onPrimary: palette.onAccent,
    secondary: palette.accent,
    onSecondary: palette.onAccent,
    error: palette.error,
    onError: palette.onAccent,
    surface: palette.surface,
    onSurface: palette.textPrimary,
    onSurfaceVariant: palette.textSecondary,
    surfaceContainerHighest: palette.body,
    outline: palette.borderEmphasized,
    outlineVariant: palette.border,
    primaryContainer: palette.accentSoft,
    onPrimaryContainer: palette.textPrimary,
    secondaryContainer: procapIce,
    onSecondaryContainer: procapNavy,
  );
  final textTheme = _textTheme(palette);

  return ThemeData(
    colorScheme: colorScheme,
    extensions: [palette.brightness == Brightness.light ? _lightExtras : _darkExtras],
    scaffoldBackgroundColor: palette.body,
    fontFamily: 'Poppins',
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: palette.body,
      foregroundColor: palette.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: textTheme.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: palette.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card), side: BorderSide(color: palette.border)),
    ),
    badgeTheme: const BadgeThemeData(backgroundColor: procapIce, textColor: Color(0xFF0A1A40)),
    chipTheme: ChipThemeData(
      // The design's outlined pills; the lit one fills light indigo.
      backgroundColor: Colors.transparent,
      selectedColor: procapIce,
      labelStyle: textTheme.labelMedium,
      secondaryLabelStyle: textTheme.labelMedium?.copyWith(color: procapNavy, fontWeight: FontWeight.w600),
      side: WidgetStateBorderSide.resolveWith(
        (states) => BorderSide(color: states.contains(WidgetState.selected) ? procapIce : palette.border, width: 1.5),
      ),
      shape: const StadiumBorder(),
      showCheckmark: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.x4, vertical: Spacing.x4),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.element), borderSide: BorderSide(color: palette.controlBorder)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.element), borderSide: BorderSide(color: palette.controlBorder)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.element), borderSide: BorderSide(color: palette.accent, width: 2)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.element), borderSide: BorderSide(color: palette.error)),
      labelStyle: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
      errorStyle: textTheme.bodySmall?.copyWith(color: palette.error),
    ),
    // The one main action on a screen: large and full width (PRD UI rule 5).
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        textStyle: textTheme.labelLarge,
        backgroundColor: palette.textPrimary,
        foregroundColor: palette.body,
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: palette.textPrimary,
        textStyle: textTheme.labelLarge,
      ),
    ),
    // An off switch must be as easy to see as an on one.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? palette.onAccent : palette.controlBorder,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? palette.accent : palette.surface,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? palette.accent : palette.controlBorder,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.surface,
      indicatorColor: palette.accentSoft,
      // Icon plus a word on every tab, always: users must never guess what an icon means.
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? textTheme.labelMedium!.copyWith(color: palette.accent, fontWeight: FontWeight.w700)
            : textTheme.labelMedium!.copyWith(color: palette.textSecondary),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 26,
          color: states.contains(WidgetState.selected) ? palette.accent : palette.textSecondary,
        ),
      ),
    ),
  );
}

/// Body text is 16, not the prototype's 14: easier to read on small phones (see docs/adr/0001).
TextTheme _textTheme(_Palette palette) {
  TextStyle style(double size, FontWeight weight, Color color) => TextStyle(
        fontFamily: 'Poppins',
        fontSize: size,
        height: 1.4,
        color: color,
        fontWeight: weight,
      );

  return TextTheme(
    headlineSmall: style(24, FontWeight.w600, palette.textPrimary),
    titleLarge: style(20, FontWeight.w600, palette.textPrimary),
    titleMedium: style(18, FontWeight.w600, palette.textPrimary),
    bodyLarge: style(16, FontWeight.w400, palette.textPrimary),
    bodyMedium: style(16, FontWeight.w400, palette.textPrimary),
    bodySmall: style(14, FontWeight.w400, palette.textSecondary),
    labelLarge: style(16, FontWeight.w600, palette.textPrimary),
    labelMedium: style(14, FontWeight.w500, palette.textPrimary),
  );
}

