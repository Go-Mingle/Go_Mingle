import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/cache_client/cache_client.dart';
import 'package:gomingle_customer_mobile/core/theme/gm_colors.dart';
import 'package:gomingle_customer_mobile/core/theme/gm_spacing.dart';
import 'package:gomingle_customer_mobile/core/theme/gm_text.dart';

export 'package:gomingle_customer_mobile/core/theme/gm_colors.dart';
export 'package:gomingle_customer_mobile/core/theme/gm_scale.dart';
export 'package:gomingle_customer_mobile/core/theme/gm_spacing.dart';
export 'package:gomingle_customer_mobile/core/theme/gm_text.dart';

/// Light and dark themes of the Mingler app, built from the design tokens.
abstract final class GoMingleTheme {
  static const String bodyFont = GmText.family;

  static ThemeData light() => _build(GmColors.light, Brightness.light);

  static ThemeData dark() => _build(GmColors.dark, Brightness.dark);

  static ThemeData _build(GmColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.brand,
      onPrimary: c.onBrand,
      secondary: c.accent,
      onSecondary: c.onBrand,
      error: c.danger,
      onError: c.onBrand,
      surface: c.bgPrimary,
      onSurface: c.contentPrimary,
      surfaceContainerHighest: c.bgSecondary,
      outline: c.borderPrimary,
      outlineVariant: c.borderSecondary,
    );
    final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(GmRadius.pill));
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(GmRadius.pill),
          borderSide: BorderSide(color: color),
        );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: GmText.family,
      scaffoldBackgroundColor: c.bgPrimary,
      extensions: [c],
      textTheme: TextTheme(
        headlineLarge: GmText.h2.copyWith(color: c.contentPrimary),
        headlineMedium: GmText.h3.copyWith(color: c.contentPrimary),
        titleLarge: GmText.h4.copyWith(color: c.contentPrimary),
        titleMedium: GmText.h5.copyWith(color: c.contentPrimary),
        titleSmall: GmText.h6.copyWith(color: c.contentPrimary),
        bodyLarge: GmText.bodyL.copyWith(color: c.contentPrimary),
        bodyMedium: GmText.bodyS.copyWith(color: c.contentSecondary),
        bodySmall: GmText.micro.copyWith(color: c.contentSecondary),
        labelLarge: GmText.button.copyWith(color: c.onBrand),
        labelMedium: GmText.bodySEm.copyWith(color: c.contentSecondary),
        labelSmall: GmText.microEm.copyWith(color: c.contentSecondary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bgPrimary,
        foregroundColor: c.contentPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GmText.h5.copyWith(color: c.contentPrimary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.bgInput,
        hintStyle: GmText.bodyL.copyWith(color: c.contentTertiary),
        contentPadding: const EdgeInsets.symmetric(horizontal: GmSpace.l, vertical: 14),
        border: border(c.borderSecondary),
        enabledBorder: border(c.borderSecondary),
        focusedBorder: border(c.accent),
        errorBorder: border(c.danger),
        focusedErrorBorder: border(c.danger),
        errorStyle: GmText.micro.copyWith(color: c.danger),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.brand,
          foregroundColor: c.onBrand,
          disabledBackgroundColor: c.bgTertiary,
          disabledForegroundColor: c.contentTertiary,
          minimumSize: const Size.fromHeight(52),
          textStyle: GmText.button,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GmRadius.button)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: c.brand, textStyle: GmText.microEm),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.contentPrimary,
          backgroundColor: c.bgSecondary,
          side: BorderSide(color: c.borderSecondary),
          minimumSize: const Size.fromHeight(52),
          textStyle: GmText.button,
          shape: pill,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: c.bgSecondary, surfaceTintColor: Colors.transparent),
      dialogTheme: DialogThemeData(backgroundColor: c.bgSecondary, surfaceTintColor: Colors.transparent),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.bgInverse,
        contentTextStyle: GmText.bodyS.copyWith(color: c.bgPrimary),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.brand),
      dividerTheme: DividerThemeData(color: c.borderSecondary, thickness: 1),
    );
  }
}

/// Holds the chosen theme mode and remembers it between launches.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController({CacheClient? cache})
      : _cache = cache,
        super(_restore(cache));

  static const String cacheKey = 'theme_mode';

  final CacheClient? _cache;

  static ThemeMode _restore(CacheClient? cache) {
    final saved = cache?.read<String>(key: cacheKey);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == saved,
      // The app is designed dark-first.
      orElse: () => ThemeMode.dark,
    );
  }

  void setMode(ThemeMode mode) {
    value = mode;
    _cache?.write<String>(key: cacheKey, value: mode.name);
  }
}
