/// The onboarding answers that create an account.
class SignUpProfile {
  const SignUpProfile({
    required this.fullName,
    required this.dateOfBirth,
    required this.gender,
    required this.interestIds,
    required this.restrictions,
    required this.favouriteCuisines,
    this.email,
  });

  final String fullName;

  /// `YYYY-MM-DD`
  final String dateOfBirth;
  final String gender;
  final List<String> interestIds;
  final List<String> restrictions;
  final List<String> favouriteCuisines;

  /// Optional when signing up with a phone number.
  final String? email;
}
