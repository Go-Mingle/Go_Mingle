class CatalogInterest {
  const CatalogInterest({required this.id, required this.name, this.groupName});

  final String id;
  final String name;
  final String? groupName;
}

class CatalogAmenity {
  const CatalogAmenity({required this.id, required this.name, this.iconUrl});

  final String id;
  final String name;
  final String? iconUrl;
}

/// The lists onboarding, the profile and the filters choose from.
class Catalog {
  const Catalog({
    required this.interests,
    required this.interestMin,
    this.interestMax,
    required this.restrictions,
    required this.cuisines,
    required this.cuisineLimit,
    required this.genders,
    required this.amenities,
  });

  final List<CatalogInterest> interests;
  final int interestMin;
  /// Null means a Mingler may choose as many interests as they like.
  final int? interestMax;
  final List<String> restrictions;
  final List<String> cuisines;
  final int cuisineLimit;
  final List<String> genders;
  final List<CatalogAmenity> amenities;

  /// Interests by group, in catalogue order; ungrouped ones under "".
  Map<String, List<CatalogInterest>> get interestsByGroup {
    final groups = <String, List<CatalogInterest>>{};
    for (final i in interests) {
      groups.putIfAbsent(i.groupName ?? '', () => []).add(i);
    }
    return groups;
  }
}
