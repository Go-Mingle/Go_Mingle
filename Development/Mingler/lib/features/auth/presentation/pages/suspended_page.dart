import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:url_launcher/url_launcher.dart';

/// "Your account is suspended" (Figma: Account Suspended).
class SuspendedPage extends StatelessWidget {
  const SuspendedPage({super.key});

  static final _support = Uri(scheme: 'mailto', path: 'support@gomingle.com', query: 'subject=Account%20suspended');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            GmMessageView(
              icon: Icons.person_off_outlined,
              title: 'suspended.title'.tr(),
              message: 'suspended.message'.tr(),
              actionLabel: 'suspended.contact'.tr(),
              onAction: () => launchUrl(_support),
            ),
            Positioned(
              left: 16,
              top: 8,
              child: GmBackButton(onPressed: () => context.read<SessionCubit>().leave()),
            ),
          ],
        ),
      ),
    );
  }
}
