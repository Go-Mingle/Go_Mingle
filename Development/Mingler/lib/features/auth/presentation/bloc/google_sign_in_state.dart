part of 'google_sign_in_cubit.dart';

@freezed
sealed class GoogleSignInState with _$GoogleSignInState {
  const factory GoogleSignInState.idle() = GoogleIdle;

  /// Google's account sheet is up, or its answer is going to the API.
  const factory GoogleSignInState.working() = GoogleWorking;

  /// Google is open in a tab inside the app; the app is waiting for the result.
  const factory GoogleSignInState.waiting() = GoogleWaiting;
  const factory GoogleSignInState.signedIn({required Mingler mingler}) = GoogleSignedIn;
  const factory GoogleSignInState.needsProfile({required String signupToken, String? suggestedName}) = GoogleNeedsProfile;
  const factory GoogleSignInState.suspended({String? reason}) = GoogleSuspended;
  const factory GoogleSignInState.failure({required String message}) = GoogleFailure;
}
