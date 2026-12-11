import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';

class _Page extends StatelessWidget {
  const _Page(this.label, {this.next});

  final String label;
  final String? next;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(
          children: [
            Text(label),
            const GmBackButton(),
            if (next != null) TextButton(onPressed: () => context.push(next!), child: const Text('next')),
          ],
        ),
      );
}

GoRouter _router() => GoRouter(
      initialLocation: '/welcome',
      routes: [
        GoRoute(path: '/welcome', builder: (_, __) => const _Page('Welcome', next: '/auth/signup')),
        // A shell route: its first page is alone in the shell's own Navigator,
        // like the sign-up, onboarding and profile edit pages of the app.
        ShellRoute(
          builder: (_, __, child) => child,
          routes: [
            GoRoute(
              path: '/auth/:intent',
              builder: (_, __) => const _Page('Number', next: '/auth/signup/code'),
              routes: [GoRoute(path: 'code', builder: (_, __) => const _Page('Code'))],
            ),
          ],
        ),
      ],
    );

void main() {
  testWidgets('the back button leaves a shell route and steps back inside one', (tester) async {
    await tester.pumpWidget(MaterialApp.router(theme: GoMingleTheme.dark(), routerConfig: _router()));
    await tester.tap(find.text('next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('next'));
    await tester.pumpAndSettle();
    expect(find.text('Code'), findsOneWidget);

    await tester.tap(find.byType(GmBackButton));
    await tester.pumpAndSettle();
    expect(find.text('Number'), findsOneWidget);

    await tester.tap(find.byType(GmBackButton));
    await tester.pumpAndSettle();
    expect(find.text('Welcome'), findsOneWidget);
  });

  testWidgets('a custom back action replaces the default', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(theme: GoMingleTheme.dark(), home: Scaffold(body: GmBackButton(onPressed: () => tapped = true))),
    );
    await tester.tap(find.byType(GmBackButton));
    expect(tapped, isTrue);
  });
}
