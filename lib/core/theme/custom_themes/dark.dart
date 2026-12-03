part of '../app_theme.dart';

ThemeData get _darkThemeData {
  const colorScheme = ColorScheme(
    brightness: Brightness.dark,

    // PRIMARY COLORS (The Main Brand)
    primary: Color(0xFFA6ACFF), // Vibrant Lavender
    onPrimary: Color(0xFF131853),
    primaryContainer: Color(0xFF323B7C), // Deep, rich violet
    onPrimaryContainer: Color(0xFFCACDF5),

    // SECONDARY COLORS (The Accent)
    secondary: Color(0xFF5CE1E6), // Bright Cyan
    onSecondary: Color(0xFF003739),
    secondaryContainer: Color(0xFF004F53),
    onSecondaryContainer: Color(0xFF99F5F8),

    // TERTIARY COLORS (The Balancing Accent)
    tertiary: Color(0xFFFF9EAA), // Vibrant Pastel Coral/Pink
    onTertiary: Color(0xFF530018),
    tertiaryContainer: Color(0xFF75122B),
    onTertiaryContainer: Color(0xFFFFD9DF),

    // ERROR COLORS (Destructive Actions)
    error: Color(0xFFFF897D),
    onError: Color(0xFF601410),
    errorContainer: Color(0xFF8C1D18),
    onErrorContainer: Color(0xFFFFDAD6),

    // BACKGROUND & SURFACE COLORS (The Canvas)
    surfaceContainerHighest: Color(0xFF1B1E27),
    surfaceContainerHigh: Color(0xFF1B1E27),
    surfaceContainer: Color(0xFF22263A),
    surfaceContainerLow: Color(0xFF1A1D2D),
    surfaceContainerLowest: Color(0xFF151724),
    surface: Color(0xFF0F111A),

    onSurface: Color(0xFFE2E6FF),
    onSurfaceVariant: Color(0xFF8F95B2),
    surfaceTint: Color(0xFFA6ACFF),

    // OUTLINES & BORDERS
    outline: Color(0xFF757B9A),
    outlineVariant: Color(0xFF383E59),

    // INVERSE COLORS
    inverseSurface: Color(0xFFE2E6FF),
    onInverseSurface: Color(0xFF0F111A),
    inversePrimary: Color(0xFF3F48B2),

    // SHADOWS & SCRIMS
    shadow: Colors.black,
    scrim: Colors.black87,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    textTheme: AppTypography.textTheme,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: colorScheme.surface,

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFFA6ACFF),
      ),
    ),

    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) {
            if (states.contains(WidgetState.hovered)) {
              return colorScheme.onSurface;
            }
            return colorScheme.onSurfaceVariant;
          },
        ),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFA6ACFF),
        foregroundColor: const Color(0xFF131853),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFFA6ACFF),
        side: const BorderSide(color: Color(0xFF757B9A)),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF22263A),
        foregroundColor: const Color(0xFFA6ACFF),
      ),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF323B7C),
      foregroundColor: Color(0xFFCACDF5),
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0F111A),
      foregroundColor: Color(0xFFE2E6FF),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    ),

    popupMenuTheme: const PopupMenuThemeData(
      color: Color(0xFF22263A),
      surfaceTintColor: Colors.transparent,
    ),

    extensions: [
      CalorieBarColors.dark(),
      HeatmapThemeColors.dark(),
      DynamicPaletteColors.dark(),
    ],
  );
}
