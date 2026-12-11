import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';

/// The outcome of a correct code: signed in, or a sign-up to finish.
sealed class VerificationResult {
  const VerificationResult();
}

class SignedIn extends VerificationResult {
  const SignedIn(this.mingler);

  final Mingler mingler;
}

class NeedsProfile extends VerificationResult {
  const NeedsProfile(this.signupToken);

  /// Proves the number or email was verified; good for 30 minutes.
  final String signupToken;
}
