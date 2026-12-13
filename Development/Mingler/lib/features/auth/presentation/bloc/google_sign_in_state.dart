part of 'google_sign_in_cubit.dart';

@freezed
sealed class GoogleSignInState with _$GoogleSignInState {
  const factory GoogleSignInState.idle() = GoogleIdle;

  /// The browser is open; the app is waiting for the result.
  const factory GoogleSignInState.waiting() = GoogleWaiting;
  const factory GoogleSignInState.signedIn({required Mingler mingler}) = GoogleSignedIn;
  const factory GoogleSignInState.needsProfile({required String signupToken, String? suggestedName}) = GoogleNeedsProfile;
  const factory GoogleSignInState.suspended({String? reason}) = GoogleSuspended;
  const factory GoogleSignInState.failure({required String message}) = GoogleFailure;
}
