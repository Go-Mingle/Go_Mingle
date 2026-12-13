import 'package:flutter/material.dart';

/// Type scale from the design (Figma text styles; Poppins throughout).
///
/// Headings sit a step below the Figma frames: on a real phone at arm's
/// length the frame sizes read as zoomed in (GM-370).
abstract final class GmText {
  static const String family = 'Poppins';

  /// Heading/H2/Semibold: screen titles in onboarding.
  static const h2 = TextStyle(fontFamily: family, fontSize: 26, fontWeight: FontWeight.w600, letterSpacing: -0.5, height: 1.2);

  /// Heading/H3: page titles.
  static const h3 = TextStyle(fontFamily: family, fontSize: 21, fontWeight: FontWeight.w600, letterSpacing: -0.5, height: 1.2);

  /// Heading/H4/Bold: section titles ("Happening Now").
  static const h4 = TextStyle(fontFamily: family, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.5);

  /// Heading/H5: card titles in detail pages.
  static const h5 = TextStyle(fontFamily: family, fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.25);

  /// Heading/H6/Semibold: card titles.
  static const h6 = TextStyle(fontFamily: family, fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: -0.25);

  /// Body/Large/Regular.
  static const bodyL = TextStyle(fontFamily: family, fontSize: 15, fontWeight: FontWeight.w400, letterSpacing: -0.25);

  /// Body/Small/Regular.
  static const bodyS = TextStyle(fontFamily: family, fontSize: 14, fontWeight: FontWeight.w400, letterSpacing: -0.25);

  /// Body/Small/Emphasis: chips.
  static const bodySEm = TextStyle(fontFamily: family, fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: -0.25);

  /// Body/Micro/Regular: meta lines on cards.
  static const micro = TextStyle(fontFamily: family, fontSize: 12, fontWeight: FontWeight.w400, letterSpacing: -0.25);

  /// Body/Micro/Emphasis: badges, "See all".
  static const microEm = TextStyle(fontFamily: family, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: -0.25);

  /// Body/Utility/Button/Large.
  static const button = TextStyle(fontFamily: family, fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.25);
}
