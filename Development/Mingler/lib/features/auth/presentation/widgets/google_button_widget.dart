import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gomingle_customer_mobile/core/di/injection.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/google_sign_in_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [url] in a tab inside the app (a Custom Tab over GoMingle, never a
/// separate browser app): Google allows sign-in there, but not in a web view.
Future<bool> openInAppTab(Uri url) => launchUrl(url, mode: LaunchMode.inAppBrowserView);

/// "Continue with Google" (GM-367): signs in, or starts a sign-up with the
/// email already verified. Works the same on the welcome and log-in screens.
class ContinueWithGoogleButton extends StatelessWidget {
  const ContinueWithGoogleButton({this.cubit, super.key});

  /// For tests; a new one from the app's use cases otherwise.
  final GoogleSignInCubit? cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<GoogleSignInCubit>(
      create: (_) => cubit ?? GoogleSignInCubit(signIn: getIt(), page: getIt(), collect: getIt(), open: openInAppTab),
      child: const _GoogleButtonView(),
    );
  }
}

class _GoogleButtonView extends StatefulWidget {
  const _GoogleButtonView();

  @override
  State<_GoogleButtonView> createState() => _GoogleButtonViewState();
}

class _GoogleButtonViewState extends State<_GoogleButtonView> with WidgetsBindingObserver {
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the Google tab: look for the result straight away.
    if (state == AppLifecycleState.resumed) context.read<GoogleSignInCubit>().check();
  }

  Future<void> _showWaiting() async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    final cubit = context.read<GoogleSignInCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      builder: (sheet) => BlocProvider.value(value: cubit, child: const _WaitingSheet()),
    );
    _sheetOpen = false;
  }

  void _closeSheet() {
    if (_sheetOpen) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return BlocConsumer<GoogleSignInCubit, GoogleSignInState>(
      listener: (context, state) {
        final session = context.read<SessionCubit>();
        switch (state) {
          case GoogleWaiting():
            unawaited(_showWaiting());
          case GoogleSignedIn(:final mingler):
            _closeSheet();
            session.signedIn(mingler);
          case GoogleNeedsProfile(:final signupToken, :final suggestedName):
            _closeSheet();
            session.startSignUp(signupToken, suggestedName: suggestedName);
          case GoogleSuspended(:final reason):
            _closeSheet();
            session.suspended(reason);
          case GoogleFailure(:final message):
            _closeSheet();
            showGmSnack(context, message);
          case GoogleIdle():
            _closeSheet();
          case GoogleWorking():
            break;
        }
      },
      builder: (context, state) => GmSecondaryButton(
        label: 'auth.continueGoogle'.tr(),
        leading: state is GoogleWorking
            ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.contentPrimary))
            : Icon(Icons.account_circle_outlined, color: c.contentPrimary),
        onPressed: state is GoogleWaiting || state is GoogleWorking ? null : () => context.read<GoogleSignInCubit>().start(),
      ),
    );
  }
}

class _WaitingSheet extends StatelessWidget {
  const _WaitingSheet();

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(GmSpace.xl, GmSpace.xl, GmSpace.xl, GmSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 2.6, color: c.brand)),
            const SizedBox(height: GmSpace.l),
            Text('auth.googleWaitingTitle'.tr(), textAlign: TextAlign.center, style: GmText.h5.copyWith(color: c.contentPrimary)),
            const SizedBox(height: GmSpace.s),
            Text('auth.googleWaitingBody'.tr(), textAlign: TextAlign.center, style: GmText.bodyS.copyWith(color: c.contentSecondary)),
            const SizedBox(height: GmSpace.xl),
            GmSecondaryButton(label: 'common.cancel'.tr(), onPressed: () => context.read<GoogleSignInCubit>().cancel()),
          ],
        ),
      ),
    );
  }
}
