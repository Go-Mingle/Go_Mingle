/// Where a point is (GM-375): the short label for Home's location line and the
/// parts that fill a profile's city and area.
class PlaceAddress {
  const PlaceAddress({required this.label, required this.fullAddress, required this.areaDistrict, required this.city});

  /// "Phase 8, Karachi".
  final String label;
  final String fullAddress;
  final String areaDistrict;
  final String city;

  @override
  bool operator ==(Object other) =>
      other is PlaceAddress &&
      other.label == label &&
      other.fullAddress == fullAddress &&
      other.areaDistrict == areaDistrict &&
      other.city == city;

  @override
  int get hashCode => Object.hash(label, fullAddress, areaDistrict, city);
}
