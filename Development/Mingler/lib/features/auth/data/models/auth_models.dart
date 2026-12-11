import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/features/auth/data/models/mingler_model.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/code_delivery.dart';

part 'auth_models.freezed.dart';
part 'auth_models.g.dart';

@freezed
abstract class SentToModel with _$SentToModel {
  const factory SentToModel({String? phone, String? email}) = _SentToModel;

  factory SentToModel.fromJson(Map<String, dynamic> json) => _$SentToModelFromJson(json);
}

/// `POST auth/code`
@freezed
abstract class CodeDeliveryModel with _$CodeDeliveryModel {
  const factory CodeDeliveryModel({
    required SentToModel sentTo,
    @Default(600) int expiresInSeconds,
    @Default(30) int resendAfterSeconds,
  }) = _CodeDeliveryModel;

  const CodeDeliveryModel._();

  factory CodeDeliveryModel.fromJson(Map<String, dynamic> json) => _$CodeDeliveryModelFromJson(json);

  CodeDelivery toEntity() => CodeDelivery(
        maskedPhone: sentTo.phone,
        maskedEmail: sentTo.email,
        expiresInSeconds: expiresInSeconds,
        resendAfterSeconds: resendAfterSeconds,
      );
}

/// A signed-in session: `POST auth/verify` (existing account), `auth/register`.
@freezed
abstract class AuthSessionModel with _$AuthSessionModel {
  const factory AuthSessionModel({
    required String accessToken,
    required String refreshToken,
    required MinglerModel mingler,
  }) = _AuthSessionModel;

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) => _$AuthSessionModelFromJson(json);
}
