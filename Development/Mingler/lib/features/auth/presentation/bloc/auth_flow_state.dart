part of 'auth_flow_cubit.dart';

enum AuthFlowStatus { initial, loading, codeSent, signedIn, needsProfile, failure }

/// The number/email and code steps of sign-up and log-in.
@freezed
abstract class AuthFlowState with _$AuthFlowState {
  const factory AuthFlowState({
    required AuthIntent intent,
    @Default(AuthFlowStatus.initial) AuthFlowStatus status,
    AuthIdentity? identity,
    CodeDelivery? delivery,

    /// When "Request another code" becomes available.
    DateTime? resendAt,
    Mingler? mingler,
    String? signupToken,
    String? errorMessage,
    String? errorCode,
  }) = _AuthFlowState;
}
