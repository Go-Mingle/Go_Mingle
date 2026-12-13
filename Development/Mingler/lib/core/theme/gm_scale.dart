import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Fits the design to the phone it runs on.
///
/// The screens are drawn for a 390-point-wide phone. On narrower phones,
/// or when the phone's own font or display size is set large, the text
/// grew past what the layout was made for and every screen looked zoomed
/// in. This scales text with the screen width and keeps the phone's font
/// setting within a range the layout can hold, while still honouring it.
abstract final class GmScale {
  /// The width the Figma frames are drawn at.
  static const double designWidth = 390;

  /// Smallest share of the design size text may shrink to on small phones.
  static const double minWidthFactor = 0.85;

  /// The phone's font setting is honoured between these two.
  static const double minSystemText = 0.9;
  static const double maxSystemText = 1.1;

  /// How much text is scaled on a screen [width] points wide whose own
  /// font setting is [systemScale].
  static double textFactor({required double width, required double systemScale}) {
    final widthFactor = (width / designWidth).clamp(minWidthFactor, 1.0);
    final system = systemScale.clamp(minSystemText, maxSystemText);
    return widthFactor * system;
  }

  /// Wraps the app so every screen gets the fitted text scale.
  static Widget builder(BuildContext context, Widget? child) {
    final media = MediaQuery.of(context);
    final width = math.min(media.size.width, media.size.height);
    final factor = textFactor(width: width, systemScale: media.textScaler.scale(14) / 14);
    return MediaQuery(
      data: media.copyWith(textScaler: TextScaler.linear(factor)),
      child: child ?? const SizedBox.shrink(),
    );
  }
}
