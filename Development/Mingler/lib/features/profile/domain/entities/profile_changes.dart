/// The fields a Mingler can change on their profile (GM-3). Null = unchanged.
class ProfileChanges {
  const ProfileChanges({
    this.fullName,
    this.email,
    this.gender,
    this.city,
    this.area,
    this.interestIds,
    this.restrictions,
    this.favouriteCuisines,
  });

  final String? fullName;
  final String? email;
  final String? gender;
  final String? city;
  final String? area;
  final List<String>? interestIds;
  final List<String>? restrictions;
  final List<String>? favouriteCuisines;

  Map<String, Object> toMap() => {
        if (fullName != null) 'fullName': fullName!,
        if (email != null) 'email': email!,
        if (gender != null) 'gender': gender!,
        if (city != null) 'city': city!,
        if (area != null) 'area': area!,
        if (interestIds != null) 'interestIds': interestIds!,
        if (restrictions != null) 'restrictions': restrictions!,
        if (favouriteCuisines != null) 'favouriteCuisines': favouriteCuisines!,
      };
}
