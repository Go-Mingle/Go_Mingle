import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/utils/validators.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/auth_identity.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/auth_flow_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/widgets/flow_scaffold.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/widgets/google_button_widget.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/widgets/phone_input.dart';

/// "What's your number?" / "Welcome Back": the first step of sign-up and log-in,
/// by mobile number or by email.
class IdentityPage extends StatefulWidget {
  const IdentityPage({required this.useEmail, super.key});

  final bool useEmail;

  @override
  State<IdentityPage> createState() => _IdentityPageState();
}

class _IdentityPageState extends State<IdentityPage> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  AuthIdentity? _read() {
    final raw = _controller.text.trim();
    if (widget.useEmail) return GmValidators.isEmail(raw) ? AuthIdentity.email(raw.toLowerCase()) : null;
    final phone = GmValidators.normalisePhone(raw);
    return phone == null ? null : AuthIdentity.phone(phone);
  }

  void _submit() {
    final identity = _read();
    if (identity == null) {
      setState(() => _error = (widget.useEmail ? 'auth.emailInvalid' : 'auth.phoneInvalid').tr());
      return;
    }
    setState(() => _error = null);
    final cubit = context.read<AuthFlowCubit>();
    if (cubit.state.intent == AuthIntent.signup && identity.isPhone) {
      // The optional email step comes before the code (Figma: Number → Email → Code).
      cubit.setIdentity(identity);
      context.push(AppRoutes.authEmail(AuthIntent.signup));
    } else {
      cubit.sendCode(identity);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return BlocConsumer<AuthFlowCubit, AuthFlowState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == AuthFlowStatus.codeSent && ModalRoute.of(context)?.isCurrent == true) {
          context.push(AppRoutes.authCode(state.intent));
        }
        if (state.status == AuthFlowStatus.failure && state.errorCode == 'ERR_ACCOUNT_SUSPENDED') {
          context.read<SessionCubit>().suspended(null);
        }
      },
      builder: (context, state) {
        final signup = state.intent == AuthIntent.signup;
        final serverError = state.status == AuthFlowStatus.failure && ModalRoute.of(context)?.isCurrent == true ? state.errorMessage : null;
        return FlowScaffold(
          title: signup ? (widget.useEmail ? 'auth.signupEmailTitle' : 'auth.signupPhoneTitle').tr() : 'auth.signinTitle'.tr(),
          subtitle: signup
              ? (widget.useEmail ? 'auth.signupEmailSubtitle' : 'auth.signupPhoneSubtitle').tr()
              : (widget.useEmail ? 'auth.signinEmailSubtitle' : 'auth.signinPhoneSubtitle').tr(),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.useEmail)
                TextField(
                  controller: _controller,
                  autofocus: true,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  style: GmText.bodyL.copyWith(color: c.contentPrimary),
                  decoration: InputDecoration(hintText: 'auth.emailHint'.tr(), errorText: _error ?? serverError),
                )
              else
                PhoneInput(controller: _controller, errorText: _error ?? serverError, onSubmitted: (_) => _submit()),
              const SizedBox(height: GmSpace.m),
              Center(
                child: TextButton(
                  onPressed: () => context.pushReplacement(AppRoutes.auth(state.intent, email: !widget.useEmail)),
                  child: Text((widget.useEmail ? 'auth.usePhone' : 'auth.useEmail').tr()),
                ),
              ),
              const SizedBox(height: GmSpace.l),
              Row(
                children: [
                  Expanded(child: Divider(color: c.borderSecondary)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: GmSpace.m),
                    child: Text('common.or'.tr(), style: GmText.micro.copyWith(color: c.contentSecondary)),
                  ),
                  Expanded(child: Divider(color: c.borderSecondary)),
                ],
              ),
              const SizedBox(height: GmSpace.l),
              const ContinueWithGoogleButton(),
            ],
          ),
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GmPrimaryButton(
                label: (signup ? 'auth.sendCode' : 'auth.login').tr(),
                isLoading: state.status == AuthFlowStatus.loading,
                onPressed: _submit,
              ),
              const SizedBox(height: GmSpace.ml),
              Text.rich(
                TextSpan(
                  text: (signup ? 'welcome.haveAccount' : 'auth.noAccount').tr(),
                  children: [
                    TextSpan(
                      text: (signup ? 'welcome.logIn' : 'auth.signUp').tr(),
                      style: GmText.microEm.copyWith(color: c.brand),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () => context.pushReplacement(
                              AppRoutes.auth(signup ? AuthIntent.signin : AuthIntent.signup, email: widget.useEmail),
                            ),
                    ),
                  ],
                ),
                style: GmText.micro.copyWith(color: c.contentSecondary),
              ),
            ],
          ),
        );
      },
    );
  }
}
