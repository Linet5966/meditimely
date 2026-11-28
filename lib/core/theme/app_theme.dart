import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Calming, warm Material 3 palette for Timely Meditimely.
class AppTheme {
  const AppTheme._();

  // Brand calming palette
  static const Color tealPrimary = Color(0xFF0D9488);
  static const Color tealContainer = Color(0xFFCCFBF1);
  static const Color softGreen = Color(0xFF34D399);
  static const Color softGreenContainer = Color(0xFFD1FAE5);
  static const Color warmCoral = Color(0xFFFB7185);
  static const Color warmCoralContainer = Color(0xFFFFE4E6);
  static const Color creamSurface = Color(0xFFFFFDF8);
  static const Color softSlateText = Color(0xFF1E293B);
  static const Color calmAmber = Color(0xFFF59E0B);

  static ThemeData light({
    ColorScheme? dynamicScheme,
    bool highContrast = false,
  }) {
    final baseScheme = dynamicScheme ??
        ColorScheme.fromSeed(
          seedColor: tealPrimary,
          primary: tealPrimary,
          secondary: softGreen,
          tertiary: warmCoral,
          surface: creamSurface,
          brightness: Brightness.light,
        );

    final scheme = highContrast
        ? baseScheme.copyWith(
            primary: const Color(0xFF005A52),
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: Colors.black,
            outline: Colors.black87,
          )
        : baseScheme;

    return _buildTheme(scheme, highContrast: highContrast);
  }

  static ThemeData dark({
    ColorScheme? dynamicScheme,
    bool highContrast = false,
  }) {
    final baseScheme = dynamicScheme ??
        ColorScheme.fromSeed(
          seedColor: tealPrimary,
          primary: const Color(0xFF2DD4BF),
          secondary: softGreen,
          tertiary: const Color(0xFFFDA4AF),
          surface: const Color(0xFF0F172A),
          brightness: Brightness.dark,
        );

    final scheme = highContrast
        ? baseScheme.copyWith(
            surface: Colors.black,
            onSurface: Colors.white,
            outline: Colors.white70,
          )
        : baseScheme;

    return _buildTheme(scheme, highContrast: highContrast);
  }

  static ThemeData _buildTheme(
    ColorScheme scheme, {
    required bool highContrast,
  }) {
    final baseText = GoogleFonts.plusJakartaSansTextTheme().apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: baseText.copyWith(
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          fontSize: 16,
          height: 1.45,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: highContrast
                ? scheme.outline
                : scheme.outlineVariant.withValues(alpha: 0.45),
            width: highContrast ? 1.5 : 1,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 76,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        showDragHandle: true,
        backgroundColor: scheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}

/// Reusable soft gradient & glassmorphism decoration helpers.
class CalmDecorations {
  const CalmDecorations._();

  static BoxDecoration softHeroGradient(ColorScheme scheme) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          scheme.primaryContainer.withValues(alpha: 0.72),
          scheme.secondaryContainer.withValues(alpha: 0.52),
          scheme.tertiaryContainer.withValues(alpha: 0.35),
        ],
      ),
      border: Border.all(
        color: scheme.outlineVariant.withValues(alpha: 0.4),
      ),
    );
  }

  static BoxDecoration glassCard(ColorScheme scheme) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      color: scheme.surface.withValues(alpha: 0.78),
      border: Border.all(
        color: Colors.white.withValues(alpha: 0.35),
      ),
      boxShadow: [
        BoxShadow(
          color: scheme.primary.withValues(alpha: 0.06),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }
}
