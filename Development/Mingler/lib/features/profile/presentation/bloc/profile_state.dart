part of 'profile_cubit.dart';

enum ProfileStatus { initial, loading, success, failure }

@freezed
abstract class ProfileState with _$ProfileState {
  const factory ProfileState({
    @Default(ProfileStatus.initial) ProfileStatus status,
    Mingler? mingler,
    String? errorMessage,
    @Default(<String, String>{}) Map<String, String> fieldErrors,

    /// "Use my current location" (GM-375): looking it up, what was found, or why not.
    @Default(false) bool isLocating,
    PlaceAddress? foundPlace,
    String? locateError,
  }) = _ProfileState;
}
