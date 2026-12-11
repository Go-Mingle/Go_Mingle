part of 'onboarding_cubit.dart';

enum OnboardingStatus { editing, submitting, success, failure }

/// The answers collected across the onboarding steps (Figma: Onboarding Flow).
@freezed
abstract class OnboardingState with _$OnboardingState {
  const factory OnboardingState({
    required String signupToken,
    @Default('') String fullName,
    DateTime? dateOfBirth,
    String? gender,
    @Default(<String>[]) List<String> interestIds,
    @Default(<String>[]) List<String> restrictions,
    @Default(<String>[]) List<String> favouriteCuisines,
    @Default(OnboardingStatus.editing) OnboardingStatus status,
    Mingler? mingler,
    String? errorMessage,
    @Default(<String, String>{}) Map<String, String> fieldErrors,
  }) = _OnboardingState;

  const OnboardingState._();

  String get firstName => fullName.trim().split(' ').first;
}
