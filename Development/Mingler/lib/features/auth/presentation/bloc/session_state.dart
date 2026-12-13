part of 'session_cubit.dart';

/// Who is using the app right now.
@freezed
sealed class SessionState with _$SessionState {
  /// Checking the saved session at start-up.
  const factory SessionState.initial() = SessionInitial;
  const factory SessionState.loading() = SessionLoading;
  /// [isNewAccount]: just signed up; the welcome and permission screens come next.
  const factory SessionState.authenticated({required Mingler mingler, @Default(false) bool isNewAccount}) = SessionAuthenticated;

  /// The number or email is verified; the onboarding steps create the account.
  const factory SessionState.signingUp({required String signupToken, String? suggestedName}) = SessionSigningUp;

  /// Browsing without an account.
  const factory SessionState.guest() = SessionGuest;
  const factory SessionState.unauthenticated() = SessionUnauthenticated;
  const factory SessionState.suspended({String? reason}) = SessionSuspended;
}
