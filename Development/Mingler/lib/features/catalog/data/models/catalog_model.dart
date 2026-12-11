import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/entities/catalog.dart';

part 'catalog_model.freezed.dart';
part 'catalog_model.g.dart';

@freezed
abstract class CatalogInterestModel with _$CatalogInterestModel {
  const factory CatalogInterestModel({required String id, required String name, String? groupName}) = _CatalogInterestModel;

  factory CatalogInterestModel.fromJson(Map<String, dynamic> json) => _$CatalogInterestModelFromJson(json);
}

@freezed
abstract class CatalogAmenityModel with _$CatalogAmenityModel {
  const factory CatalogAmenityModel({required String id, required String name, String? iconUrl}) = _CatalogAmenityModel;

  factory CatalogAmenityModel.fromJson(Map<String, dynamic> json) => _$CatalogAmenityModelFromJson(json);
}

@freezed
abstract class InterestLimitsModel with _$InterestLimitsModel {
  const factory InterestLimitsModel({@Default(3) int min, @Default(10) int max}) = _InterestLimitsModel;

  factory InterestLimitsModel.fromJson(Map<String, dynamic> json) => _$InterestLimitsModelFromJson(json);
}

/// `GET catalog`
@freezed
abstract class CatalogModel with _$CatalogModel {
  const factory CatalogModel({
    @Default(<CatalogInterestModel>[]) List<CatalogInterestModel> interests,
    @Default(InterestLimitsModel()) InterestLimitsModel interestLimits,
    @Default(<String>[]) List<String> restrictions,
    @Default(<String>[]) List<String> cuisines,
    @Default(3) int cuisineLimit,
    @Default(<String>[]) List<String> genders,
    @Default(<CatalogAmenityModel>[]) List<CatalogAmenityModel> amenities,
  }) = _CatalogModel;

  const CatalogModel._();

  factory CatalogModel.fromJson(Map<String, dynamic> json) => _$CatalogModelFromJson(json);

  Catalog toEntity() => Catalog(
        interests: [for (final i in interests) CatalogInterest(id: i.id, name: i.name, groupName: i.groupName)],
        interestMin: interestLimits.min,
        interestMax: interestLimits.max,
        restrictions: restrictions,
        cuisines: cuisines,
        cuisineLimit: cuisineLimit,
        genders: genders,
        amenities: [for (final a in amenities) CatalogAmenity(id: a.id, name: a.name, iconUrl: a.iconUrl)],
      );
}
