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
import 'package:gomingle_customer_mobile/features/auth/presentation/widgets/google_button_widget.dart';

/// "Pull up a chair." (Figma: Onboarding → Sign Up).
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final small = GmText.micro.copyWith(color: c.contentSecondary);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GmBackdrop(
        child: SafeArea(
          // Scrolls on short phones or large font settings instead of overflowing.
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: GmSpace.xl),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
              children: [
                const Spacer(flex: 3),
                const _TableIllustration(),
                const SizedBox(height: GmSpace.l),
                const GmLogo(),
                const SizedBox(height: GmSpace.xl),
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
                const SizedBox(height: GmSpace.l),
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
                const SizedBox(height: GmSpace.l),
                GmSecondaryButton(
                  label: 'welcome.continueEmail'.tr(),
                  leading: Icon(Icons.mail_outline_rounded, color: c.contentPrimary),
                  onPressed: () => context.push(AppRoutes.auth(AuthIntent.signup, email: true)),
                ),
                const SizedBox(height: GmSpace.ml),
                const ContinueWithGoogleButton(),
                const SizedBox(height: GmSpace.s),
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
                        recognizer: TapGestureRecognizer()..onTap = () => context.push(AppRoutes.terms),
                      ),
                      TextSpan(text: 'welcome.and'.tr()),
                      TextSpan(
                        text: 'welcome.privacy'.tr(),
                        style: const TextStyle(decoration: TextDecoration.underline),
                        recognizer: TapGestureRecognizer()..onTap = () => context.push(AppRoutes.privacy),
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
  Widget build(BuildContext context) => const GmMark(size: 104);
}
