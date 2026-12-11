import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/auth_identity.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:url_launcher/url_launcher.dart';

/// "Pull up a chair." (Figma: Onboarding → Sign Up).
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  static final _terms = Uri.parse('https://gomingle-admin.vercel.app/terms');
  static final _privacy = Uri.parse('https://gomingle-admin.vercel.app/privacy');

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final small = GmText.micro.copyWith(color: c.contentSecondary);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GmBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: GmSpace.l),
            child: Column(
              children: [
                const Spacer(flex: 3),
                const _TableIllustration(),
                const SizedBox(height: GmSpace.xl),
                const GmLogo(),
                const SizedBox(height: GmSpace.xxl),
                Text.rich(
                  TextSpan(
                    text: 'welcome.titleStart'.tr(),
                    children: [TextSpan(text: 'welcome.titleAccent'.tr(), style: TextStyle(color: c.accent))],
                  ),
                  textAlign: TextAlign.center,
                  style: GmText.h2.copyWith(color: c.contentPrimary),
                ),
                const SizedBox(height: GmSpace.m),
                Text('welcome.subtitle'.tr(), textAlign: TextAlign.center, style: GmText.bodyL.copyWith(color: c.contentSecondary)),
                const Spacer(flex: 2),
                GmPrimaryButton(
                  label: 'welcome.continuePhone'.tr(),
                  onPressed: () => context.push(AppRoutes.auth(AuthIntent.signup)),
                ),
                const SizedBox(height: GmSpace.ml),
                Row(
                  children: [
                    Expanded(child: Divider(color: c.borderSecondary)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: GmSpace.m),
                      child: Text('common.or'.tr(), style: small),
                    ),
                    Expanded(child: Divider(color: c.borderSecondary)),
                  ],
                ),
                const SizedBox(height: GmSpace.ml),
                GmSecondaryButton(
                  label: 'welcome.continueEmail'.tr(),
                  leading: Icon(Icons.mail_outline_rounded, color: c.contentPrimary),
                  onPressed: () => context.push(AppRoutes.auth(AuthIntent.signup, email: true)),
                ),
                const SizedBox(height: GmSpace.m),
                TextButton(
                  onPressed: () => context.read<SessionCubit>().continueAsGuest(),
                  child: Text('welcome.guest'.tr(), style: GmText.button.copyWith(color: c.contentPrimary)),
                ),
                const SizedBox(height: GmSpace.l),
                Text.rich(
                  TextSpan(
                    text: 'welcome.haveAccount'.tr(),
                    children: [
                      TextSpan(
                        text: 'welcome.logIn'.tr(),
                        style: GmText.microEm.copyWith(color: c.brand),
                        recognizer: TapGestureRecognizer()..onTap = () => context.push(AppRoutes.auth(AuthIntent.signin)),
                      ),
                    ],
                  ),
                  style: small,
                ),
                const SizedBox(height: GmSpace.m),
                Text.rich(
                  TextSpan(
                    text: 'welcome.agree'.tr(),
                    children: [
                      TextSpan(
                        text: 'welcome.terms'.tr(),
                        style: const TextStyle(decoration: TextDecoration.underline),
                        recognizer: TapGestureRecognizer()..onTap = () => launchUrl(_terms),
                      ),
                      TextSpan(text: 'welcome.and'.tr()),
                      TextSpan(
                        text: 'welcome.privacy'.tr(),
                        style: const TextStyle(decoration: TextDecoration.underline),
                        recognizer: TapGestureRecognizer()..onTap = () => launchUrl(_privacy),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: small,
                ),
                const SizedBox(height: GmSpace.ml),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A round table seen from above with guests around it and one open seat,
/// the idea of the brand mark at hero size.
class _TableIllustration extends StatelessWidget {
  const _TableIllustration();

  @override
  Widget build(BuildContext context) => const GmMark(size: 132);
}
