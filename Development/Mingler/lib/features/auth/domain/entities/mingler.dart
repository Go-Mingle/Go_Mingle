/// An interest picked by a Mingler.
class InterestRef {
  const InterestRef({required this.id, required this.name});

  final String id;
  final String name;
}

/// The signed-in Mingler's own profile.
class Mingler {
  const Mingler({
    required this.id,
    required this.fullName,
    required this.initials,
    required this.avatarColor,
    required this.interests,
    required this.restrictions,
    required this.favouriteCuisines,
    required this.isProMingler,
    required this.loyaltyPoints,
    this.photoUrl,
    this.email,
    this.phone,
    this.dateOfBirth,
    this.gender,
    this.city,
    this.area,
  });

  final String id;
  final String fullName;
  final String initials;

  /// `#RRGGBB`, the colour behind the initials when there is no photo.
  final String avatarColor;
  final String? photoUrl;
  final String? email;

  /// `+923XXXXXXXXX`
  final String? phone;

  /// `YYYY-MM-DD`
  final String? dateOfBirth;

  /// MALE | FEMALE | PREFER_NOT_TO_SAY
  final String? gender;
  final String? city;
  final String? area;
  final List<InterestRef> interests;
  final List<String> restrictions;
  final List<String> favouriteCuisines;
  final bool isProMingler;
  final int loyaltyPoints;

  String get firstName => fullName.split(' ').first;

  List<String> get interestIds => [for (final i in interests) i.id];
}
