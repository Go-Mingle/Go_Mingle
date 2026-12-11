import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/auth_identity.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/code_delivery.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/verification_result.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/request_code_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/verify_code_use_case.dart';

part 'auth_flow_cubit.freezed.dart';
part 'auth_flow_state.dart';

/// Requests and checks the 6-digit code for one sign-up or log-in.
class AuthFlowCubit extends Cubit<AuthFlowState> {
  AuthFlowCubit({
    required AuthIntent intent,
    required RequestCodeUseCase requestCode,
    required VerifyCodeUseCase verifyCode,
    DateTime Function()? now,
  })  : _requestCode = requestCode,
        _verifyCode = verifyCode,
        _now = now ?? DateTime.now,
        super(AuthFlowState(intent: intent));

  final RequestCodeUseCase _requestCode;
  final VerifyCodeUseCase _verifyCode;
  final DateTime Function() _now;

  /// Remembers the number or email without sending a code yet (the optional
  /// email step of a phone sign-up comes in between).
  void setIdentity(AuthIdentity identity) => emit(state.copyWith(identity: identity, errorMessage: null, errorCode: null));

  Future<void> sendCode([AuthIdentity? identity]) async {
    final id = identity ?? state.identity;
    if (id == null) return;
    emit(state.copyWith(identity: id, status: AuthFlowStatus.loading, errorMessage: null, errorCode: null));
    final result = await _requestCode(id, state.intent);
    result.fold(
      (f) => emit(state.copyWith(status: AuthFlowStatus.failure, errorMessage: f.message, errorCode: _code(f))),
      (d) => emit(
        state.copyWith(
          status: AuthFlowStatus.codeSent,
          delivery: d,
          resendAt: _now().add(Duration(seconds: d.resendAfterSeconds)),
        ),
      ),
    );
  }

  Future<void> verify(String code) async {
    final id = state.identity;
    if (id == null) return;
    emit(state.copyWith(status: AuthFlowStatus.loading, errorMessage: null, errorCode: null));
    final result = await _verifyCode(id, state.intent, code);
    result.fold(
      (f) => emit(state.copyWith(status: AuthFlowStatus.failure, errorMessage: f.message, errorCode: _code(f))),
      (r) => switch (r) {
        SignedIn(:final mingler) => emit(state.copyWith(status: AuthFlowStatus.signedIn, mingler: mingler)),
        NeedsProfile(:final signupToken) => emit(state.copyWith(status: AuthFlowStatus.needsProfile, signupToken: signupToken)),
      },
    );
  }

  static String? _code(Failure f) => switch (f) {
        ServerFailure(:final code) => code,
        AuthFailure(:final code) => code,
        _ => null,
      };
}
