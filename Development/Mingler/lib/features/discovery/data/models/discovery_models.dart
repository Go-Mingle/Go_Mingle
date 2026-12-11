import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/features/discovery/domain/entities/discovery.dart';

part 'discovery_models.freezed.dart';
part 'discovery_models.g.dart';

@freezed
abstract class TopicRefModel with _$TopicRefModel {
  const factory TopicRefModel({required String id, required String name}) = _TopicRefModel;

  const TopicRefModel._();

  factory TopicRefModel.fromJson(Map<String, dynamic> json) => _$TopicRefModelFromJson(json);

  TopicRef toEntity() => TopicRef(id: id, name: name);
}

@freezed
abstract class TablePlaceModel with _$TablePlaceModel {
  const factory TablePlaceModel({
    required String id,
    required String name,
    String? area,
    String? city,
    String? coverPhotoUrl,
    double? latitude,
    double? longitude,
  }) = _TablePlaceModel;

  const TablePlaceModel._();

  factory TablePlaceModel.fromJson(Map<String, dynamic> json) => _$TablePlaceModelFromJson(json);

  TablePlace toEntity() =>
      TablePlace(id: id, name: name, area: area, city: city, coverPhotoUrl: coverPhotoUrl, latitude: latitude, longitude: longitude);
}

/// An interest table from `GET tables`, a card's `nextTable`, or a detail page's `tables`.
@freezed
abstract class InterestTableModel with _$InterestTableModel {
  const factory InterestTableModel({
    required String id,
    String? name,
    TopicRefModel? topic,
    String? imageUrl,
    String? date,
    String? time,
    int? durationMinutes,
    int? maxGuests,
    @Default(0) int seatsBooked,
    @Default(0) int seatsLeft,
    @Default(false) bool isFull,
    @Default('PENDING') String status,
    @Default(false) bool isConfirmed,
    @Default(false) bool proMinglerTable,
    double? priceFromPkr,
    @Default(<TopicRefModel>[]) List<TopicRefModel> interests,
    TablePlaceModel? restaurant,
    double? distanceKm,
  }) = _InterestTableModel;

  const InterestTableModel._();

  factory InterestTableModel.fromJson(Map<String, dynamic> json) => _$InterestTableModelFromJson(json);

  InterestTableCard toEntity() => InterestTableCard(
        id: id,
        name: name,
        topic: topic?.toEntity(),
        imageUrl: imageUrl,
        date: date,
        time: time,
        durationMinutes: durationMinutes,
        maxGuests: maxGuests,
        seatsBooked: seatsBooked,
        seatsLeft: seatsLeft,
        isFull: isFull,
        status: status,
        isConfirmed: isConfirmed,
        proMinglerTable: proMinglerTable,
        priceFromPkr: priceFromPkr,
        interests: [for (final i in interests) i.toEntity()],
        place: restaurant?.toEntity(),
        distanceKm: distanceKm,
      );
}

/// A restaurant from `GET restaurants` and `GET restaurants/map`.
@freezed
abstract class RestaurantCardModel with _$RestaurantCardModel {
  const factory RestaurantCardModel({
    required String id,
    required String name,
    String? cuisine,
    String? area,
    String? city,
    String? coverPhotoUrl,
    String? logoUrl,
    double? latitude,
    double? longitude,
    double? distanceKm,
    double? rating,
    @Default(0) int reviewCount,
    @Default(0) int upcomingTables,
    InterestTableModel? nextTable,
  }) = _RestaurantCardModel;

  const RestaurantCardModel._();

  factory RestaurantCardModel.fromJson(Map<String, dynamic> json) => _$RestaurantCardModelFromJson(json);

  RestaurantCard toEntity() => RestaurantCard(
        id: id,
        name: name,
        cuisine: cuisine,
        area: area,
        city: city,
        coverPhotoUrl: coverPhotoUrl,
        logoUrl: logoUrl,
        latitude: latitude,
        longitude: longitude,
        distanceKm: distanceKm,
        rating: rating,
        reviewCount: reviewCount,
        upcomingTables: upcomingTables,
        nextTable: nextTable?.toEntity(),
      );
}

@freezed
abstract class PhotoModel with _$PhotoModel {
  const factory PhotoModel({required String id, required String url, @Default(false) bool isCover}) = _PhotoModel;

  factory PhotoModel.fromJson(Map<String, dynamic> json) => _$PhotoModelFromJson(json);
}

@freezed
abstract class AmenityModel with _$AmenityModel {
  const factory AmenityModel({required String id, required String name, String? iconUrl}) = _AmenityModel;

  factory AmenityModel.fromJson(Map<String, dynamic> json) => _$AmenityModelFromJson(json);
}

@freezed
abstract class TimeRangeModel with _$TimeRangeModel {
  const factory TimeRangeModel({required String start, required String end}) = _TimeRangeModel;

  factory TimeRangeModel.fromJson(Map<String, dynamic> json) => _$TimeRangeModelFromJson(json);
}

@freezed
abstract class OpeningDayModel with _$OpeningDayModel {
  const factory OpeningDayModel({
    required String day,
    @Default(false) bool open,
    @Default(<TimeRangeModel>[]) List<TimeRangeModel> ranges,
  }) = _OpeningDayModel;

  factory OpeningDayModel.fromJson(Map<String, dynamic> json) => _$OpeningDayModelFromJson(json);
}

@freezed
abstract class CourseModel with _$CourseModel {
  const factory CourseModel({required String course, @Default(1) int choose, @Default(<String>[]) List<String> options}) = _CourseModel;

  factory CourseModel.fromJson(Map<String, dynamic> json) => _$CourseModelFromJson(json);
}

@freezed
abstract class MenuOptionModel with _$MenuOptionModel {
  const factory MenuOptionModel({
    required String id,
    required String name,
    required double pricePkr,
    @Default(<CourseModel>[]) List<CourseModel> courses,
  }) = _MenuOptionModel;

  factory MenuOptionModel.fromJson(Map<String, dynamic> json) => _$MenuOptionModelFromJson(json);
}

@freezed
abstract class MenuModel with _$MenuModel {
  const factory MenuModel({String? pdfUrl, @Default(<MenuOptionModel>[]) List<MenuOptionModel> options}) = _MenuModel;

  factory MenuModel.fromJson(Map<String, dynamic> json) => _$MenuModelFromJson(json);
}

/// `GET restaurants/:id`: the card fields plus the profile.
@freezed
abstract class RestaurantDetailModel with _$RestaurantDetailModel {
  const factory RestaurantDetailModel({
    required String id,
    required String name,
    String? cuisine,
    String? area,
    String? city,
    String? coverPhotoUrl,
    String? logoUrl,
    double? latitude,
    double? longitude,
    double? distanceKm,
    double? rating,
    @Default(0) int reviewCount,
    @Default(0) int upcomingTables,
    String? description,
    String? address,
    String? phone,
    String? website,
    String? houseRules,
    String? dressCode,
    bool? servesAlcohol,
    @Default(<PhotoModel>[]) List<PhotoModel> photos,
    @Default(<AmenityModel>[]) List<AmenityModel> amenities,
    @Default(<OpeningDayModel>[]) List<OpeningDayModel> openingHours,
    @Default(MenuModel()) MenuModel menu,
    @Default(<InterestTableModel>[]) List<InterestTableModel> tables,
  }) = _RestaurantDetailModel;

  const RestaurantDetailModel._();

  factory RestaurantDetailModel.fromJson(Map<String, dynamic> json) => _$RestaurantDetailModelFromJson(json);

  RestaurantDetail toEntity() {
    final upcoming = [for (final t in tables) t.toEntity()];
    return RestaurantDetail(
      card: RestaurantCard(
        id: id,
        name: name,
        cuisine: cuisine,
        area: area,
        city: city,
        coverPhotoUrl: coverPhotoUrl,
        logoUrl: logoUrl,
        latitude: latitude,
        longitude: longitude,
        distanceKm: distanceKm,
        rating: rating,
        reviewCount: reviewCount,
        upcomingTables: upcomingTables,
        nextTable: upcoming.isEmpty ? null : upcoming.first,
      ),
      description: description,
      address: address,
      phone: phone,
      website: website,
      houseRules: houseRules,
      dressCode: dressCode,
      servesAlcohol: servesAlcohol,
      photos: [
        for (final p in photos) p.url,
        if (photos.isEmpty && coverPhotoUrl != null) coverPhotoUrl!,
      ],
      amenities: [for (final a in amenities) Amenity(id: a.id, name: a.name)],
      openingHours: [
        for (final d in openingHours) OpeningDay(day: d.day, isOpen: d.open, ranges: [for (final r in d.ranges) (r.start, r.end)]),
      ],
      menuPdfUrl: menu.pdfUrl,
      menuOptions: [
        for (final o in menu.options)
          MenuOption(id: o.id, name: o.name, pricePkr: o.pricePkr, courses: [for (final c in o.courses) (c.course, c.options)]),
      ],
      tables: upcoming,
    );
  }
}
