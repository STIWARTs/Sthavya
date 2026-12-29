import 'package:material_ui/material_ui.dart';

/// Bay Markings light palette (section 4.1).
abstract final class SthavyaPalette {
  static const ink = Color(0xFF0E1C45);
  static const inkSoft = Color(0xFF3E4A70);
  static const inkMuted = Color(0xFF5F6988);
  static const canvas = Color(0xFFF1F3F7);
  static const surface = Color(0xFFFFFFFF);
  static const sunken = Color(0xFFE6E9F0);
  static const line = Color(0xFFD9DDE7);
  static const kerb = Color(0xFFFFC400);
  static const kerbSoft = Color(0xFFFFF3C2);
  static const kerbInk = Color(0xFF7A5200);
  static const route = Color(0xFF1D5FE0);
  static const go = Color(0xFF0B6A47);
  static const goSoft = Color(0xFFDDF3E9);
  static const stop = Color(0xFFB42318);
  static const stopSoft = Color(0xFFFDE8E6);
}

/// Bay Markings dark palette (section 4.2).
abstract final class SthavyaDarkPalette {
  static const ink = Color(0xFFF1F4FC);
  static const inkSoft = Color(0xFFB4BCD9);
  static const inkMuted = Color(0xFF8E98BC);
  static const canvas = Color(0xFF0B1330);
  static const surface = Color(0xFF131C40);
  static const sunken = Color(0xFF1B2650);
  static const line = Color(0xFF28335F);
  static const kerb = Color(0xFFFFC400);
  static const kerbSoft = Color(0xFF3A2F00);
  static const kerbInk = Color(0xFFFFD54A);
  static const route = Color(0xFF6FA0FF);
  static const go = Color(0xFF3DD29B);
  static const goSoft = Color(0xFF0F3A2B);
  static const stop = Color(0xFFFF8F85);
  static const stopSoft = Color(0xFF451714);
}

/// Compatibility aliases mapped to the Bay Markings light palette.
abstract final class SthavyaColors {
  static const primary = SthavyaPalette.ink;
  static const primaryPressed = Color(0xFF091330);
  static const primarySoft = SthavyaPalette.sunken;
  static const primaryBorder = SthavyaPalette.line;
  static const accent = SthavyaPalette.kerb;

  static const background = SthavyaPalette.canvas;
  static const surface = SthavyaPalette.surface;
  static const surfaceMuted = SthavyaPalette.sunken;

  static const text = SthavyaPalette.ink;
  static const textSecondary = SthavyaPalette.inkSoft;
  static const textMuted = SthavyaPalette.inkMuted;

  static const border = SthavyaPalette.line;
  static const borderStrong = SthavyaPalette.line;

  static const success = SthavyaPalette.go;
  static const successSoft = SthavyaPalette.goSoft;
  static const successBorder = SthavyaPalette.goSoft;

  static const pending = SthavyaPalette.kerbInk;
  static const pendingSoft = SthavyaPalette.kerbSoft;
  static const pendingBorder = SthavyaPalette.kerbSoft;

  static const error = SthavyaPalette.stop;
  static const errorSoft = SthavyaPalette.stopSoft;
  static const errorBorder = SthavyaPalette.stopSoft;

  static const neutral = SthavyaPalette.inkSoft;
  static const neutralSoft = SthavyaPalette.sunken;

  static const route = SthavyaPalette.route;
  static const kerb = SthavyaPalette.kerb;
}

abstract final class SthavyaSpace {
  static const s1 = 4.0;
  static const s2 = 8.0;
  static const s3 = 12.0;
  static const s4 = 16.0;
  static const s5 = 20.0;
  static const s6 = 24.0;
  static const s8 = 32.0;
  static const s10 = 40.0;
  static const screenX = 20.0;
}

/// Compatibility spacing aliases.
abstract final class SthavyaSpacing {
  static const xs = SthavyaSpace.s1;
  static const sm = SthavyaSpace.s2;
  static const md = SthavyaSpace.s3;
  static const lg = SthavyaSpace.s4;
  static const xl = SthavyaSpace.s5;
  static const xxl = SthavyaSpace.s6;
  static const xxxl = SthavyaSpace.s8;
}

abstract final class SthavyaRadius {
  static const plate = 6.0;
  static const control = 12.0;
  static const mapControl = 14.0;
  static const surface = 20.0;
  static const sheet = 28.0;

  // Compatibility aliases
  static const sm = plate;
  static const button = control;
  static const input = control;
  static const card = surface;
  static const pill = 999.0;
}

abstract final class SthavyaShadow {
  static const float = [
    BoxShadow(color: Color(0x1F0E1C45), blurRadius: 16, offset: Offset(0, 4)),
    BoxShadow(color: Color(0x140E1C45), blurRadius: 2, offset: Offset(0, 1)),
  ];
}

/// Semantic colors without a direct Material ColorScheme slot.
@immutable
class SthavyaTokens extends ThemeExtension<SthavyaTokens> {
  const SthavyaTokens({
    required this.ink,
    required this.inkSoft,
    required this.inkMuted,
    required this.canvas,
    required this.surface,
    required this.sunken,
    required this.line,
    required this.kerb,
    required this.kerbSoft,
    required this.kerbInk,
    required this.route,
    required this.go,
    required this.goSoft,
    required this.stop,
    required this.stopSoft,
    required this.primaryFill,
    required this.primaryOnFill,
  });

  final Color ink;
  final Color inkSoft;
  final Color inkMuted;
  final Color canvas;
  final Color surface;
  final Color sunken;
  final Color line;
  final Color kerb;
  final Color kerbSoft;
  final Color kerbInk;
  final Color route;
  final Color go;
  final Color goSoft;
  final Color stop;
  final Color stopSoft;
  final Color primaryFill;
  final Color primaryOnFill;

  static const light = SthavyaTokens(
    ink: SthavyaPalette.ink,
    inkSoft: SthavyaPalette.inkSoft,
    inkMuted: SthavyaPalette.inkMuted,
    canvas: SthavyaPalette.canvas,
    surface: SthavyaPalette.surface,
    sunken: SthavyaPalette.sunken,
    line: SthavyaPalette.line,
    kerb: SthavyaPalette.kerb,
    kerbSoft: SthavyaPalette.kerbSoft,
    kerbInk: SthavyaPalette.kerbInk,
    route: SthavyaPalette.route,
    go: SthavyaPalette.go,
    goSoft: SthavyaPalette.goSoft,
    stop: SthavyaPalette.stop,
    stopSoft: SthavyaPalette.stopSoft,
    primaryFill: SthavyaPalette.ink,
    primaryOnFill: Color(0xFFFFFFFF),
  );

  static const dark = SthavyaTokens(
    ink: SthavyaDarkPalette.ink,
    inkSoft: SthavyaDarkPalette.inkSoft,
    inkMuted: SthavyaDarkPalette.inkMuted,
    canvas: SthavyaDarkPalette.canvas,
    surface: SthavyaDarkPalette.surface,
    sunken: SthavyaDarkPalette.sunken,
    line: SthavyaDarkPalette.line,
    kerb: SthavyaDarkPalette.kerb,
    kerbSoft: SthavyaDarkPalette.kerbSoft,
    kerbInk: SthavyaDarkPalette.kerbInk,
    route: SthavyaDarkPalette.route,
    go: SthavyaDarkPalette.go,
    goSoft: SthavyaDarkPalette.goSoft,
    stop: SthavyaDarkPalette.stop,
    stopSoft: SthavyaDarkPalette.stopSoft,
    primaryFill: SthavyaDarkPalette.kerb,
    primaryOnFill: SthavyaPalette.ink,
  );

  static SthavyaTokens of(BuildContext context) {
    return Theme.of(context).extension<SthavyaTokens>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  SthavyaTokens copyWith({
    Color? ink,
    Color? inkSoft,
    Color? inkMuted,
    Color? canvas,
    Color? surface,
    Color? sunken,
    Color? line,
    Color? kerb,
    Color? kerbSoft,
    Color? kerbInk,
    Color? route,
    Color? go,
    Color? goSoft,
    Color? stop,
    Color? stopSoft,
    Color? primaryFill,
    Color? primaryOnFill,
  }) => SthavyaTokens(
    ink: ink ?? this.ink,
    inkSoft: inkSoft ?? this.inkSoft,
    inkMuted: inkMuted ?? this.inkMuted,
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    sunken: sunken ?? this.sunken,
    line: line ?? this.line,
    kerb: kerb ?? this.kerb,
    kerbSoft: kerbSoft ?? this.kerbSoft,
    kerbInk: kerbInk ?? this.kerbInk,
    route: route ?? this.route,
    go: go ?? this.go,
    goSoft: goSoft ?? this.goSoft,
    stop: stop ?? this.stop,
    stopSoft: stopSoft ?? this.stopSoft,
    primaryFill: primaryFill ?? this.primaryFill,
    primaryOnFill: primaryOnFill ?? this.primaryOnFill,
  );

  @override
  SthavyaTokens lerp(ThemeExtension<SthavyaTokens>? other, double t) {
    if (other is! SthavyaTokens) return this;
    return SthavyaTokens(
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      sunken: Color.lerp(sunken, other.sunken, t)!,
      line: Color.lerp(line, other.line, t)!,
      kerb: Color.lerp(kerb, other.kerb, t)!,
      kerbSoft: Color.lerp(kerbSoft, other.kerbSoft, t)!,
      kerbInk: Color.lerp(kerbInk, other.kerbInk, t)!,
      route: Color.lerp(route, other.route, t)!,
      go: Color.lerp(go, other.go, t)!,
      goSoft: Color.lerp(goSoft, other.goSoft, t)!,
      stop: Color.lerp(stop, other.stop, t)!,
      stopSoft: Color.lerp(stopSoft, other.stopSoft, t)!,
      primaryFill: Color.lerp(primaryFill, other.primaryFill, t)!,
      primaryOnFill: Color.lerp(primaryOnFill, other.primaryOnFill, t)!,
    );
  }
}

const _displayFamily = 'BarlowSemiCondensed';
const _bodyFamily = 'Hind';
const _displayFallback = ['Hind'];

TextTheme sthavyaTextTheme(Color ink, Color soft, {bool useSystemFont = false}) {
  TextStyle display(double size, double heightPx, FontWeight weight, Color? c) =>
      TextStyle(
        fontFamily: useSystemFont ? null : _displayFamily,
        fontFamilyFallback: useSystemFont ? null : _displayFallback,
        fontSize: size,
        height: heightPx / size,
        fontWeight: weight,
        color: c,
      );

  TextStyle body(double size, double heightPx, FontWeight weight, Color? c) =>
      TextStyle(
        fontFamily: useSystemFont ? null : _bodyFamily,
        fontSize: size,
        height: heightPx / size,
        fontWeight: weight,
        color: c,
      );

  return TextTheme(
    headlineLarge: display(28, 32, FontWeight.w700, ink),
    headlineMedium: display(28, 32, FontWeight.w700, ink),
    headlineSmall: display(22, 26, FontWeight.w600, ink),
    titleLarge: display(22, 26, FontWeight.w600, ink),
    titleMedium: display(18, 22, FontWeight.w600, ink),
    titleSmall: display(16, 20, FontWeight.w600, ink),
    labelLarge: display(17, 20, FontWeight.w600, null),
    bodyLarge: body(16, 24, FontWeight.w400, ink),
    bodyMedium: body(15, 22, FontWeight.w400, ink),
    bodySmall: body(13, 18, FontWeight.w400, soft),
    labelMedium: body(13, 16, FontWeight.w600, ink),
    labelSmall: body(12, 16, FontWeight.w500, soft),
  );
}

TextStyle sthavyaPrice(Color ink, {double size = 24, bool useSystemFont = false}) =>
    TextStyle(
      fontFamily: useSystemFont ? null : _displayFamily,
      fontFamilyFallback: useSystemFont ? null : _displayFallback,
      fontSize: size,
      height: (size + 4) / size,
      fontWeight: FontWeight.w700,
      color: ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

TextStyle sthavyaPriceSmall(Color color, {bool useSystemFont = false}) =>
    TextStyle(
      fontFamily: useSystemFont ? null : _displayFamily,
      fontFamilyFallback: useSystemFont ? null : _displayFallback,
      fontSize: 16,
      height: 20 / 16,
      fontWeight: FontWeight.w600,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

abstract final class SthavyaTheme {
  static List<BoxShadow> get cardShadow => const [];
  static List<BoxShadow> get floatShadow => SthavyaShadow.float;

  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static ThemeData light({bool useSystemFont = false}) =>
      _build(SthavyaTokens.light, Brightness.light, useSystemFont: useSystemFont);

  static ThemeData dark({bool useSystemFont = false}) =>
      _build(SthavyaTokens.dark, Brightness.dark, useSystemFont: useSystemFont);

  static ThemeData _build(
    SthavyaTokens t,
    Brightness brightness, {
    bool useSystemFont = false,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: t.primaryFill,
      onPrimary: t.primaryOnFill,
      primaryContainer: t.sunken,
      onPrimaryContainer: t.ink,
      secondary: t.kerb,
      onSecondary: SthavyaPalette.ink,
      secondaryContainer: t.kerbSoft,
      onSecondaryContainer: t.kerbInk,
      error: t.stop,
      onError: isDark ? SthavyaPalette.ink : Colors.white,
      errorContainer: t.stopSoft,
      onErrorContainer: t.stop,
      surface: t.surface,
      onSurface: t.ink,
      onSurfaceVariant: t.inkSoft,
      outline: t.line,
      outlineVariant: t.line,
      surfaceContainerLowest: t.surface,
      surfaceContainerLow: t.canvas,
      surfaceContainer: t.sunken,
      surfaceContainerHigh: t.sunken,
      surfaceContainerHighest: t.line,
    );

    final textTheme = sthavyaTextTheme(t.ink, t.inkSoft, useSystemFont: useSystemFont);
    final noBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(SthavyaRadius.control),
      borderSide: BorderSide.none,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: t.canvas,
      textTheme: textTheme,
      extensions: [t],
      appBarTheme: AppBarTheme(
        backgroundColor: t.canvas,
        foregroundColor: t.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.surface),
        ),
      ),
      dividerTheme: DividerThemeData(color: t.line, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.sunken,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: SthavyaSpace.s4,
          vertical: 16,
        ),
        labelStyle: textTheme.labelMedium?.copyWith(color: t.inkSoft),
        hintStyle: textTheme.bodyMedium?.copyWith(color: t.inkMuted),
        border: noBorder,
        enabledBorder: noBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.control),
          borderSide: BorderSide(color: t.route, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.control),
          borderSide: BorderSide(color: t.stop, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.control),
          borderSide: BorderSide(color: t.stop, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.primaryFill,
          foregroundColor: t.primaryOnFill,
          disabledBackgroundColor: t.sunken,
          disabledForegroundColor: t.inkMuted,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SthavyaRadius.control),
          ),
          textStyle: textTheme.labelLarge,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: t.sunken,
          foregroundColor: t.ink,
          side: BorderSide.none,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SthavyaRadius.control),
          ),
          textStyle: textTheme.labelLarge,
          elevation: 0,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.route,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SthavyaRadius.control),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: t.sunken,
        selectedColor: t.primaryFill,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.control),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(color: t.ink),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: t.primaryOnFill,
        ),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(SthavyaRadius.sheet),
          ),
        ),
        dragHandleColor: t.line,
        dragHandleSize: const Size(36, 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.surface),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyLarge,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? SthavyaDarkPalette.surface : SthavyaPalette.ink,
        actionTextColor: SthavyaPalette.kerb,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.control),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return (textTheme.labelSmall ?? const TextStyle()).copyWith(
            color: selected ? t.ink : t.inkMuted,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? t.ink : t.inkMuted, size: 24);
        }),
      ),
    );
  }
}
