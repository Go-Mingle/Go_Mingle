import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

/// The bottom navigation (Figma: Bottom Navigation). Rewards and Bookings
/// join it in the sprints that build them.
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final items = [
      (Icons.home_outlined, Icons.home_rounded, 'nav.home'.tr()),
      (Icons.explore_outlined, Icons.explore_rounded, 'nav.explore'.tr()),
      (Icons.person_outline_rounded, Icons.person_rounded, 'nav.profile'.tr()),
    ];
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(color: c.bgSecondary, border: Border(top: BorderSide(color: c.borderSecondary))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 72,
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => shell.goBranch(i, initialLocation: i == shell.currentIndex),
                      child: Semantics(
                        selected: i == shell.currentIndex,
                        button: true,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              i == shell.currentIndex ? items[i].$2 : items[i].$1,
                              color: i == shell.currentIndex ? c.brand : c.contentSecondary,
                            ),
                            const SizedBox(height: GmSpace.xxs),
                            Text(
                              items[i].$3,
                              style: GmText.microEm.copyWith(color: i == shell.currentIndex ? c.brand : c.contentSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
