import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/utils/validators.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/auth_flow_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/widgets/flow_scaffold.dart';

/// "Email address (optional)": a phone sign-up may add an email; the code
/// then goes to both.
class SignupEmailPage extends StatefulWidget {
  const SignupEmailPage({super.key});

  @override
  State<SignupEmailPage> createState() => _SignupEmailPageState();
}

class _SignupEmailPageState extends State<SignupEmailPage> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final cubit = context.read<AuthFlowCubit>();
    final identity = cubit.state.identity;
    if (identity == null) return;
    final raw = _controller.text.trim();
    if (raw.isNotEmpty && !GmValidators.isEmail(raw)) {
      setState(() => _error = 'auth.emailInvalid'.tr());
      return;
    }
    setState(() => _error = null);
    cubit.sendCode(identity.withEmail(raw.isEmpty ? null : raw.toLowerCase()));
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
      },
      builder: (context, state) {
        final serverError = state.status == AuthFlowStatus.failure ? state.errorMessage : null;
        return FlowScaffold(
          title: 'auth.optionalEmailTitle'.tr(),
          subtitle: 'auth.optionalEmailSubtitle'.tr(),
          body: TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => _submit(),
            style: GmText.bodyL.copyWith(color: c.contentPrimary),
            decoration: InputDecoration(hintText: 'auth.emailHint'.tr(), errorText: _error ?? serverError),
          ),
          footer: GmPrimaryButton(
            label: 'common.saveContinue'.tr(),
            isLoading: state.status == AuthFlowStatus.loading,
            onPressed: _submit,
          ),
        );
      },
    );
  }
}
