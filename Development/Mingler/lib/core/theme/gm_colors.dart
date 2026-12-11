import 'package:flutter/material.dart';

/// The design system's colour tokens (Figma: GoMingle-Mobile-App-Designs,
/// variables "Background/…", "Content/…", "Border/…"). Screens read them with
/// `context.gm`, never as raw hex values.
@immutable
class GmColors extends ThemeExtension<GmColors> {
  const GmColors({
    required this.bgPrimary,
    required this.bgSecondary,
    required this.bgTertiary,
    required this.bgInput,
    required this.bgInverse,
    required this.brand,
    required this.brandSoft,
    required this.brandLight,
    required this.accent,
    required this.accentSoft,
    required this.gold,
    required this.contentPrimary,
    required this.contentSecondary,
    required this.contentTertiary,
    required this.onBrand,
    required this.borderPrimary,
    required this.borderSecondary,
    required this.danger,
    required this.glowCool,
    required this.glowWarm,
    required this.shadow,
  });

  final Color bgPrimary;
  final Color bgSecondary;
  final Color bgTertiary;
  final Color bgInput;
  final Color bgInverse;

  /// Coral: primary actions, selected chips.
  final Color brand;

  /// The coral-tinted fill of a selected chip or soft button.
  final Color brandSoft;

  /// Topic badges on table cards.
  final Color brandLight;

  /// Teal: onboarding progress and highlighted words.
  final Color accent;
  final Color accentSoft;

  /// Pro-Mingler.
  final Color gold;
  final Color contentPrimary;
  final Color contentSecondary;
  final Color contentTertiary;
  final Color onBrand;
  final Color borderPrimary;
  final Color borderSecondary;
  final Color danger;
  final Color glowCool;
  final Color glowWarm;
  final Color shadow;

  static const dark = GmColors(
    bgPrimary: Color(0xFF14102A),
    bgSecondary: Color(0xFF1E1838),
    bgTertiary: Color(0xFF2E2752),
    bgInput: Color(0xFF17122F),
    bgInverse: Color(0xFFF7F5FC),
    brand: Color(0xFFFF6F5A),
    brandSoft: Color(0xFF3A1F32),
    brandLight: Color(0xFFFF8A78),
    accent: Color(0xFF14EFDE),
    accentSoft: Color(0xFF3FD6B4),
    gold: Color(0xFFFFB547),
    contentPrimary: Color(0xFFF4F1FF),
    contentSecondary: Color(0xFFD6D1EE),
    contentTertiary: Color(0xFFB9B3D6),
    onBrand: Color(0xFF14102A),
    borderPrimary: Color(0xFF3A3263),
    borderSecondary: Color(0xFF2E2752),
    danger: Color(0xFFFF6F5A),
    glowCool: Color(0x5514EFDE),
    glowWarm: Color(0x55FF6F5A),
    shadow: Color(0x38000000),
  );

  static const light = GmColors(
    bgPrimary: Color(0xFFF7F5FC),
    bgSecondary: Color(0xFFFFFFFF),
    bgTertiary: Color(0xFFEDE9F8),
    bgInput: Color(0xFFFFFFFF),
    bgInverse: Color(0xFF14102A),
    brand: Color(0xFFFF6F5A),
    brandSoft: Color(0xFFFFE9E5),
    brandLight: Color(0xFFFF8A78),
    accent: Color(0xFF0A9E92),
    accentSoft: Color(0xFF13A386),
    gold: Color(0xFFD98A12),
    contentPrimary: Color(0xFF14102A),
    contentSecondary: Color(0xFF3A3263),
    contentTertiary: Color(0xFF6B6490),
    onBrand: Color(0xFF14102A),
    borderPrimary: Color(0xFFD9D3EE),
    borderSecondary: Color(0xFFE6E1F4),
    danger: Color(0xFFE8432E),
    glowCool: Color(0x3314EFDE),
    glowWarm: Color(0x33FF6F5A),
    shadow: Color(0x1F000000),
  );

  @override
  GmColors copyWith({Color? bgPrimary, Color? brand}) => GmColors(
        bgPrimary: bgPrimary ?? this.bgPrimary,
        bgSecondary: bgSecondary,
        bgTertiary: bgTertiary,
        bgInput: bgInput,
        bgInverse: bgInverse,
        brand: brand ?? this.brand,
        brandSoft: brandSoft,
        brandLight: brandLight,
        accent: accent,
        accentSoft: accentSoft,
        gold: gold,
        contentPrimary: contentPrimary,
        contentSecondary: contentSecondary,
        contentTertiary: contentTertiary,
        onBrand: onBrand,
        borderPrimary: borderPrimary,
        borderSecondary: borderSecondary,
        danger: danger,
        glowCool: glowCool,
        glowWarm: glowWarm,
        shadow: shadow,
      );

  @override
  GmColors lerp(ThemeExtension<GmColors>? other, double t) {
    if (other is! GmColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return GmColors(
      bgPrimary: l(bgPrimary, other.bgPrimary),
      bgSecondary: l(bgSecondary, other.bgSecondary),
      bgTertiary: l(bgTertiary, other.bgTertiary),
      bgInput: l(bgInput, other.bgInput),
      bgInverse: l(bgInverse, other.bgInverse),
      brand: l(brand, other.brand),
      brandSoft: l(brandSoft, other.brandSoft),
      brandLight: l(brandLight, other.brandLight),
      accent: l(accent, other.accent),
      accentSoft: l(accentSoft, other.accentSoft),
      gold: l(gold, other.gold),
      contentPrimary: l(contentPrimary, other.contentPrimary),
      contentSecondary: l(contentSecondary, other.contentSecondary),
      contentTertiary: l(contentTertiary, other.contentTertiary),
      onBrand: l(onBrand, other.onBrand),
      borderPrimary: l(borderPrimary, other.borderPrimary),
      borderSecondary: l(borderSecondary, other.borderSecondary),
      danger: l(danger, other.danger),
      glowCool: l(glowCool, other.glowCool),
      glowWarm: l(glowWarm, other.glowWarm),
      shadow: l(shadow, other.shadow),
    );
  }
}

extension GmColorsContext on BuildContext {
  /// The current theme's colour tokens.
  GmColors get gm => Theme.of(this).extension<GmColors>() ?? GmColors.dark;
}
