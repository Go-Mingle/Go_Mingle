import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';

/// The layout every sign-up and onboarding step shares: back button,
/// optional progress, a big title and subtitle, the content, and the
/// action button pinned to the bottom.
class FlowScaffold extends StatelessWidget {
  const FlowScaffold({
    required this.title,
    required this.body,
    required this.footer,
    this.subtitle,
    this.progress,
    this.showBack = true,
    this.trailing,
    this.titleColor,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final Widget footer;

  /// `(done, total)` for the segmented bar.
  final (int, int)? progress;
  final bool showBack;

  /// Top-right action, e.g. "Skip".
  final Widget? trailing;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GmBackdrop(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(GmSpace.l, GmSpace.m, GmSpace.l, GmSpace.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (progress != null) ...[
                        GmProgressSegments(done: progress!.$1, total: progress!.$2),
                        const SizedBox(height: GmSpace.l),
                      ],
                      if (showBack || trailing != null) ...[
                        Row(
                          children: [
                            if (showBack) const GmBackButton(),
                            const Spacer(),
                            if (trailing != null) trailing!,
                          ],
                        ),
                        const SizedBox(height: GmSpace.l),
                      ],
                      Text(title, style: GmText.h2.copyWith(color: titleColor ?? c.contentPrimary)),
                      if (subtitle != null) ...[
                        const SizedBox(height: GmSpace.xs),
                        Text(subtitle!, style: GmText.bodyL.copyWith(color: c.contentSecondary)),
                      ],
                      const SizedBox(height: GmSpace.xxl),
                      body,
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(GmSpace.l, GmSpace.ml, GmSpace.l, GmSpace.ml),
                child: footer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
