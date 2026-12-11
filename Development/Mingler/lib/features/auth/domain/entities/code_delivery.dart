/// Where a sign-in code went, masked for display, and its timing.
class CodeDelivery {
  const CodeDelivery({
    required this.expiresInSeconds,
    required this.resendAfterSeconds,
    this.maskedPhone,
    this.maskedEmail,
  });

  final String? maskedPhone;
  final String? maskedEmail;
  final int expiresInSeconds;
  final int resendAfterSeconds;
}
