import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';

/// Shown while the saved session is checked.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Colors.transparent,
        body: GmBackdrop(child: Center(child: GmLogo(height: 48))),
      );
}
