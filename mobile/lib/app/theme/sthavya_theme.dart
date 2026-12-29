import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

abstract final class SthavyaColors {
  static const primary = Color(0xFF175CD3);
  static const primaryPressed = Color(0xFF154EB3);
  static const primarySoft = Color(0xFFEFF4FF);
  static const primaryBorder = Color(0xFFB2CCFF);
  static const accent = Color(0xFF0EA5E9);

  static const background = Color(0xFFF6F7F9);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF3F4F6);

  static const text = Color(0xFF111827);
  static const textSecondary = Color(0xFF4B5563);
  static const textMuted = Color(0xFF6B7280);

  static const border = Color(0xFFE5E7EB);
  static const borderStrong = Color(0xFFD1D5DB);

  static const success = Color(0xFF067647);
  static const successSoft = Color(0xFFECFDF3);
  static const successBorder = Color(0xFFABEFC6);

  static const pending = Color(0xFFB54708);
  static const pendingSoft = Color(0xFFFFFAEB);
  static const pendingBorder = Color(0xFFFEDF89);

  static const error = Color(0xFFB42318);
  static const errorSoft = Color(0xFFFEF3F2);
  static const errorBorder = Color(0xFFFECDCA);

  static const neutral = Color(0xFF344054);
  static const neutralSoft = Color(0xFFF2F4F7);
}

abstract final class SthavyaSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;
}

abstract final class SthavyaRadius {
  static const sm = 10.0;
  static const button = 12.0;
  static const input = 14.0;
  static const card = 16.0;
  static const sheet = 24.0;
  static const pill = 999.0;
}

abstract final class SthavyaTheme {
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: SthavyaColors.text.withValues(alpha: 0.02),
      blurRadius: 6,
      offset: const Offset(0, 1),
    ),
  ];

  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static ThemeData light({bool useSystemFont = false}) {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: SthavyaColors.primary,
      onPrimary: Colors.white,
      primaryContainer: SthavyaColors.primarySoft,
      onPrimaryContainer: SthavyaColors.primaryPressed,
      secondary: SthavyaColors.accent,
      onSecondary: Colors.white,
      secondaryContainer: SthavyaColors.surfaceMuted,
      onSecondaryContainer: SthavyaColors.text,
      error: SthavyaColors.error,
      onError: Colors.white,
      errorContainer: SthavyaColors.errorSoft,
      onErrorContainer: SthavyaColors.error,
      surface: SthavyaColors.surface,
      onSurface: SthavyaColors.text,
      onSurfaceVariant: SthavyaColors.textSecondary,
      outline: SthavyaColors.borderStrong,
      outlineVariant: SthavyaColors.border,
      surfaceContainerLowest: SthavyaColors.surface,
      surfaceContainerLow: SthavyaColors.background,
      surfaceContainer: SthavyaColors.surfaceMuted,
      surfaceContainerHigh: Color(0xFFE8EEF5),
      surfaceContainerHighest: SthavyaColors.border,
    );

    final baseTextTheme = useSystemFont
        ? ThemeData.light().textTheme
        : GoogleFonts.interTextTheme(ThemeData.light().textTheme);

    TextStyle heading(double size, FontWeight weight, double height) {
      final style = TextStyle(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: -0.02 * size,
        color: SthavyaColors.text,
      );
      return useSystemFont
          ? style
          : GoogleFonts.plusJakartaSans(textStyle: style);
    }

    final textTheme = baseTextTheme.copyWith(
      headlineLarge: heading(26, FontWeight.w700, 1.2),
      headlineMedium: heading(22, FontWeight.w700, 1.25),
      headlineSmall: heading(19, FontWeight.w700, 1.25),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        height: 1.3,
        letterSpacing: -0.01 * 17,
        color: SthavyaColors.text,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: SthavyaColors.text,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: SthavyaColors.text,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        fontSize: 15,
        height: 1.45,
        color: SthavyaColors.text,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontSize: 14,
        height: 1.45,
        color: SthavyaColors.textSecondary,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        fontSize: 12,
        height: 1.4,
        color: SthavyaColors.textMuted,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: SthavyaColors.text,
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: SthavyaColors.textSecondary,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: SthavyaColors.textSecondary,
      ),
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(SthavyaRadius.input),
      borderSide: const BorderSide(color: SthavyaColors.borderStrong),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: SthavyaColors.background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: SthavyaColors.surface,
        foregroundColor: SthavyaColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: heading(18, FontWeight.w700, 1.25),
        shape: const Border(bottom: BorderSide(color: SthavyaColors.border)),
      ),
      cardTheme: CardThemeData(
        color: SthavyaColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.card),
          side: const BorderSide(color: SthavyaColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: SthavyaColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SthavyaColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: SthavyaSpacing.lg,
          vertical: 14,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: SthavyaColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: SthavyaColors.textMuted,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.input),
          borderSide: const BorderSide(
            color: SthavyaColors.primary,
            width: 1.8,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.input),
          borderSide: const BorderSide(color: SthavyaColors.error, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.input),
          borderSide: const BorderSide(color: SthavyaColors.error, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: SthavyaColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: SthavyaColors.border,
          disabledForegroundColor: SthavyaColors.textMuted,
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SthavyaRadius.button),
          ),
          textStyle: textTheme.labelLarge,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SthavyaColors.text,
          side: const BorderSide(color: SthavyaColors.borderStrong),
          backgroundColor: SthavyaColors.surface,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SthavyaRadius.button),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: SthavyaColors.primary,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SthavyaRadius.sm),
          ),
          textStyle: textTheme.labelMedium?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SthavyaColors.surface,
        selectedColor: SthavyaColors.primarySoft,
        side: const BorderSide(color: SthavyaColors.borderStrong),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.pill),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(color: SthavyaColors.text),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: SthavyaColors.primary,
        ),
        checkmarkColor: SthavyaColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: SthavyaColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: SthavyaColors.primarySoft,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return (textTheme.labelSmall ?? const TextStyle()).copyWith(
            color: selected
                ? SthavyaColors.primary
                : SthavyaColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? SthavyaColors.primary
                : SthavyaColors.textSecondary,
            size: 22,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: SthavyaColors.text,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SthavyaRadius.button),
        ),
      ),
    );
  }
}
