import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

/// The coral call to action ("Send Code", "Save & Continue").
class GmPrimaryButton extends StatelessWidget {
  const GmPrimaryButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final enabled = onPressed != null && !isLoading;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GmRadius.button),
        boxShadow: enabled ? [BoxShadow(color: c.brand.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 6))] : null,
      ),
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        child: isLoading
            ? SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: c.onBrand))
            : Text(label),
      ),
    );
  }
}

/// Outlined full-width button ("Continue with Google").
class GmSecondaryButton extends StatelessWidget {
  const GmSecondaryButton({required this.label, required this.onPressed, this.leading, super.key});

  final String label;
  final VoidCallback? onPressed;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: GmSpace.ml)],
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

/// The small coral-outlined button on cards ("Join Table").
class GmSoftButton extends StatelessWidget {
  const GmSoftButton({required this.label, required this.onPressed, this.height = 32, super.key});

  final String label;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Material(
      color: c.brandSoft,
      shape: StadiumBorder(side: BorderSide(color: c.brand)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: SizedBox(
          height: height,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: GmSpace.l),
              child: Text(label, style: GmText.microEm.copyWith(color: c.brand)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round icon button on the secondary surface (back, bell, share).
class GmIconButton extends StatelessWidget {
  const GmIconButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 56,
    this.isSoft = false,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;

  /// Coral outline on the brand-tinted fill, as next to "Join Table".
  final bool isSoft;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isSoft ? c.brandSoft : c.bgSecondary,
        shape: CircleBorder(side: isSoft ? BorderSide(color: c.brand) : BorderSide.none),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Icon(icon, size: size * 0.43, color: isSoft ? c.brand : c.contentPrimary),
          ),
        ),
      ),
    );
  }
}

/// The round back button at the top of every flow screen.
class GmBackButton extends StatelessWidget {
  const GmBackButton({this.onPressed, this.size = 56, super.key});

  final VoidCallback? onPressed;
  final double size;

  /// Goes back one screen. Uses the router, not the nearest Navigator: a page
  /// that opens a shell route (sign-up, onboarding, profile edit) is the only
  /// page of the shell's own Navigator, which has nothing to pop.
  static void goBack(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GmIconButton(
      size: size,
      icon: Icons.arrow_back_rounded,
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: onPressed ?? () => goBack(context),
    );
  }
}
