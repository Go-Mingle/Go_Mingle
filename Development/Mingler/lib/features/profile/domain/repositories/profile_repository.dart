import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/entities/profile_changes.dart';

abstract class ProfileRepository {
  Future<Either<Failure, Mingler>> update(ProfileChanges changes);

  /// [bytes] of a JPEG, PNG or WebP photo.
  Future<Either<Failure, Mingler>> uploadPhoto(List<int> bytes, String contentType);

  Future<Either<Failure, Mingler>> removePhoto();
}
