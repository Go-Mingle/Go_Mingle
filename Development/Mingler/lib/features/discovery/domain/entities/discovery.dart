/// A point on the map.
class GeoPoint {
  const GeoPoint(this.lat, this.lng);

  final double lat;
  final double lng;

  @override
  bool operator ==(Object other) => other is GeoPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);
}

/// The visible area of the map.
class GeoBounds {
  const GeoBounds({required this.north, required this.south, required this.east, required this.west});

  final double north;
  final double south;
  final double east;
  final double west;
}

class TopicRef {
  const TopicRef({required this.id, required this.name});

  final String id;
  final String name;
}

/// The restaurant an interest table is held at.
class TablePlace {
  const TablePlace({required this.id, required this.name, this.area, this.city, this.coverPhotoUrl, this.latitude, this.longitude});

  final String id;
  final String name;
  final String? area;
  final String? city;
  final String? coverPhotoUrl;
  final double? latitude;
  final double? longitude;
}

/// An interest table as the cards show it.
class InterestTableCard {
  const InterestTableCard({
    required this.id,
    required this.seatsLeft,
    required this.seatsBooked,
    required this.isFull,
    required this.isConfirmed,
    required this.status,
    required this.proMinglerTable,
    required this.interests,
    this.name,
    this.topic,
    this.imageUrl,
    this.date,
    this.time,
    this.durationMinutes,
    this.maxGuests,
    this.priceFromPkr,
    this.place,
    this.distanceKm,
  });

  final String id;
  final String? name;
  final TopicRef? topic;
  final String? imageUrl;

  /// `YYYY-MM-DD`
  final String? date;

  /// `HH:MM`
  final String? time;
  final int? durationMinutes;
  final int? maxGuests;
  final int seatsBooked;
  final int seatsLeft;
  final bool isFull;

  /// PENDING | COMING_SOON | CONFIRMED
  final String status;
  final bool isConfirmed;
  final bool proMinglerTable;
  final double? priceFromPkr;
  final List<TopicRef> interests;
  final TablePlace? place;
  final double? distanceKm;

  String get title => name ?? topic?.name ?? '';

  bool get isComingSoon => status == 'COMING_SOON';

  /// The badge on the card: the topic, else the first interest.
  String? get badge => topic?.name ?? (interests.isEmpty ? null : interests.first.name);
}

/// A restaurant as the listing cards show it (GM-11).
class RestaurantCard {
  const RestaurantCard({
    required this.id,
    required this.name,
    required this.reviewCount,
    required this.upcomingTables,
    this.cuisine,
    this.area,
    this.city,
    this.coverPhotoUrl,
    this.logoUrl,
    this.latitude,
    this.longitude,
    this.distanceKm,
    this.rating,
    this.nextTable,
  });

  final String id;
  final String name;
  final String? cuisine;
  final String? area;
  final String? city;
  final String? coverPhotoUrl;
  final String? logoUrl;
  final double? latitude;
  final double? longitude;
  final double? distanceKm;
  final double? rating;
  final int reviewCount;
  final int upcomingTables;
  final InterestTableCard? nextTable;

  String get location => [area, city].whereType<String>().where((s) => s.isNotEmpty).join(', ');
}

class OpeningDay {
  const OpeningDay({required this.day, required this.isOpen, required this.ranges});

  final String day;
  final bool isOpen;

  /// `HH:MM–HH:MM` pairs.
  final List<(String, String)> ranges;
}

class MenuOption {
  const MenuOption({required this.id, required this.name, required this.pricePkr, required this.courses});

  final String id;
  final String name;
  final double pricePkr;

  /// Course name and the dishes to choose from.
  final List<(String, List<String>)> courses;
}

class Amenity {
  const Amenity({required this.id, required this.name});

  final String id;
  final String name;
}

/// A restaurant's full profile (GM-12).
class RestaurantDetail {
  const RestaurantDetail({
    required this.card,
    required this.photos,
    required this.amenities,
    required this.openingHours,
    required this.menuOptions,
    required this.tables,
    this.description,
    this.address,
    this.phone,
    this.website,
    this.houseRules,
    this.dressCode,
    this.servesAlcohol,
    this.menuPdfUrl,
  });

  final RestaurantCard card;
  final String? description;
  final String? address;
  final String? phone;
  final String? website;
  final String? houseRules;
  final String? dressCode;
  final bool? servesAlcohol;
  final List<String> photos;
  final List<Amenity> amenities;
  final List<OpeningDay> openingHours;
  final String? menuPdfUrl;
  final List<MenuOption> menuOptions;

  /// Interest tables of the next 7 days.
  final List<InterestTableCard> tables;
}

/// One page of results.
class PageOf<T> {
  const PageOf({required this.items, required this.total});

  final List<T> items;
  final int total;
}

/// Date window of the Home feed's "Happening Now" chips.
enum TableWindow { today, week, month, all }

/// Filters for the interest-table feed.
class TableQuery {
  const TableQuery({
    this.window = TableWindow.all,
    this.interestIds = const [],
    this.text,
    this.near,
    this.radiusKm,
    this.byDistance = false,
    this.limit = 20,
    this.offset = 0,
  });

  final TableWindow window;
  final List<String> interestIds;
  final String? text;
  final GeoPoint? near;
  final double? radiusKm;
  final bool byDistance;
  final int limit;
  final int offset;
}

/// Filters for the restaurant list and search.
class RestaurantQuery {
  const RestaurantQuery({this.text, this.near, this.cuisines = const [], this.amenityIds = const [], this.radiusKm, this.limit = 20, this.offset = 0});

  final String? text;
  final GeoPoint? near;
  final List<String> cuisines;
  final List<String> amenityIds;
  final double? radiusKm;
  final int limit;
  final int offset;
}
