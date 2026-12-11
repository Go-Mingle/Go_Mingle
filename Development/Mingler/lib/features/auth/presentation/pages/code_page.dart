import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/utils/validators.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/auth_flow_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/widgets/flow_scaffold.dart';

/// "Enter the code" (Figma: Code, Code - Error 1–3).
class CodePage extends StatefulWidget {
  const CodePage({super.key});

  @override
  State<CodePage> createState() => _CodePageState();
}

class _CodePageState extends State<CodePage> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!GmValidators.isCode(_controller.text)) {
      setState(() => _error = 'auth.codeInvalid'.tr());
      return;
    }
    setState(() => _error = null);
    context.read<AuthFlowCubit>().verify(_controller.text);
  }

  String _sentTo(AuthFlowState s) {
    final d = s.delivery;
    final parts = [d?.maskedPhone, d?.maskedEmail].whereType<String>().toList();
    return parts.isEmpty ? (s.identity?.value ?? '') : parts.join(' ${'common.and'.tr()} ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return BlocConsumer<AuthFlowCubit, AuthFlowState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        final session = context.read<SessionCubit>();
        switch (state.status) {
          case AuthFlowStatus.signedIn:
            session.signedIn(state.mingler!);
          case AuthFlowStatus.needsProfile:
            session.startSignUp(state.signupToken!);
          case AuthFlowStatus.failure when state.errorCode == 'ERR_ACCOUNT_SUSPENDED':
            session.suspended(null);
          case AuthFlowStatus.codeSent:
            _controller.clear();
            showGmSnack(context, 'auth.codeResent'.tr());
          case AuthFlowStatus.initial:
          case AuthFlowStatus.loading:
          case AuthFlowStatus.failure:
            break;
        }
      },
      builder: (context, state) {
        final serverError = state.status == AuthFlowStatus.failure ? state.errorMessage : null;
        return FlowScaffold(
          title: 'auth.codeTitle'.tr(),
          subtitle: 'auth.codeSubtitle'.tr(args: [_sentTo(state)]),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                onSubmitted: (_) => _submit(),
                style: GmText.bodyL.copyWith(color: c.contentPrimary, letterSpacing: 4),
                decoration: InputDecoration(hintText: 'auth.codeHint'.tr()),
              ),
              const SizedBox(height: GmSpace.xs),
              _ResendLine(
                resendAt: state.resendAt,
                onResend: state.status == AuthFlowStatus.loading ? null : () => context.read<AuthFlowCubit>().sendCode(),
              ),
              if (_error != null || serverError != null) ...[
                const SizedBox(height: GmSpace.xs),
                Text(_error ?? serverError!, style: GmText.micro.copyWith(color: c.danger)),
              ],
            ],
          ),
          footer: GmPrimaryButton(
            label: 'auth.verifyCode'.tr(),
            isLoading: state.status == AuthFlowStatus.loading,
            onPressed: _submit,
          ),
        );
      },
    );
  }
}

/// "Request another code in 0:25", then a link once the wait is over.
class _ResendLine extends StatefulWidget {
  const _ResendLine({required this.resendAt, required this.onResend});

  final DateTime? resendAt;
  final VoidCallback? onResend;

  @override
  State<_ResendLine> createState() => _ResendLineState();
}

class _ResendLineState extends State<_ResendLine> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final left = widget.resendAt?.difference(DateTime.now()).inSeconds ?? 0;
    if (left > 0) {
      final text = '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}';
      return Text('auth.resendIn'.tr(args: [text]), style: GmText.micro.copyWith(color: c.contentSecondary));
    }
    return TextButton(
      style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      onPressed: widget.onResend,
      child: Text('auth.resend'.tr()),
    );
  }
}
