/// How a Mingler identifies themselves: a mobile number or an email. A
/// sign-up by phone may add an email; the same code goes to both.
class AuthIdentity {
  const AuthIdentity.phone(String value, {this.alsoEmail})
      : phone = value,
        email = null;

  const AuthIdentity.email(String value)
      : email = value,
        phone = null,
        alsoEmail = null;

  /// `+923XXXXXXXXX`
  final String? phone;
  final String? email;

  /// The optional email given during a phone sign-up.
  final String? alsoEmail;

  bool get isPhone => phone != null;

  String get value => phone ?? email!;

  AuthIdentity withEmail(String? email) =>
      isPhone ? AuthIdentity.phone(phone!, alsoEmail: (email == null || email.isEmpty) ? null : email) : this;

  @override
  bool operator ==(Object other) =>
      other is AuthIdentity && other.phone == phone && other.email == email && other.alsoEmail == alsoEmail;

  @override
  int get hashCode => Object.hash(phone, email, alsoEmail);
}

/// Signing up for a new account, or logging in to an existing one.
enum AuthIntent { signup, signin }
