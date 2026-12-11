import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';

part 'mingler_model.freezed.dart';
part 'mingler_model.g.dart';

@freezed
abstract class InterestRefModel with _$InterestRefModel {
  const factory InterestRefModel({required String id, required String name}) = _InterestRefModel;

  factory InterestRefModel.fromJson(Map<String, dynamic> json) => _$InterestRefModelFromJson(json);
}

/// `GET /me`, and the `mingler` of every sign-in answer.
@freezed
abstract class MinglerModel with _$MinglerModel {
  const factory MinglerModel({
    required String id,
    required String fullName,
    @Default('') String initials,
    @Default('#FF6F5A') String avatarColor,
    String? photoUrl,
    String? email,
    String? phone,
    String? dateOfBirth,
    String? gender,
    String? city,
    String? area,
    @Default(<InterestRefModel>[]) List<InterestRefModel> interests,
    @Default(<String>[]) List<String> restrictions,
    @Default(<String>[]) List<String> favouriteCuisines,
    @Default(false) bool isProMingler,
    @Default(0) int loyaltyPoints,
  }) = _MinglerModel;

  const MinglerModel._();

  factory MinglerModel.fromJson(Map<String, dynamic> json) => _$MinglerModelFromJson(json);

  Mingler toEntity() => Mingler(
        id: id,
        fullName: fullName,
        initials: initials,
        avatarColor: avatarColor,
        photoUrl: photoUrl,
        email: email,
        phone: phone,
        dateOfBirth: dateOfBirth,
        gender: gender,
        city: city,
        area: area,
        interests: [for (final i in interests) InterestRef(id: i.id, name: i.name)],
        restrictions: restrictions,
        favouriteCuisines: favouriteCuisines,
        isProMingler: isProMingler,
        loyaltyPoints: loyaltyPoints,
      );
}
