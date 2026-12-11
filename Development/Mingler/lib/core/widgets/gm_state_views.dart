import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/gm_buttons.dart';

class GmLoadingView extends StatelessWidget {
  const GmLoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

/// A message with an icon in a tinted circle, and an optional action
/// (empty lists, errors, "Account suspended").
class GmMessageView extends StatelessWidget {
  const GmMessageView({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(GmSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(color: c.brandSoft, shape: BoxShape.circle),
              child: Padding(padding: const EdgeInsets.all(GmSpace.l), child: Icon(icon, color: c.brand, size: 28)),
            ),
            const SizedBox(height: GmSpace.l),
            Text(title, textAlign: TextAlign.center, style: GmText.h4.copyWith(color: c.contentPrimary)),
            if (message != null) ...[
              const SizedBox(height: GmSpace.m),
              Text(message!, textAlign: TextAlign.center, style: GmText.bodyS.copyWith(color: c.contentSecondary)),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: GmSpace.xl),
              SizedBox(width: 200, child: GmPrimaryButton(label: actionLabel!, onPressed: onAction)),
            ],
          ],
        ),
      ),
    );
  }
}

class GmErrorView extends StatelessWidget {
  const GmErrorView({required this.message, required this.onRetry, super.key});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => GmMessageView(
        icon: Icons.wifi_off_rounded,
        title: 'common.errorTitle'.tr(),
        message: message,
        actionLabel: 'common.retry'.tr(),
        onAction: onRetry,
      );
}

/// Section title with a "See all" link ("Happening Now").
class GmSectionHeader extends StatelessWidget {
  const GmSectionHeader({required this.title, this.onSeeAll, super.key});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Row(
      children: [
        Expanded(
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GmText.h4.copyWith(color: c.contentPrimary)),
        ),
        if (onSeeAll != null) TextButton(onPressed: onSeeAll, child: Text('common.seeAll'.tr())),
      ],
    );
  }
}

void showGmSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
