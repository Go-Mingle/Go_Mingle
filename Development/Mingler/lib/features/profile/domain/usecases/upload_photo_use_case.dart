import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/repositories/profile_repository.dart';

class UploadPhotoUseCase {
  const UploadPhotoUseCase(this._repository);

  final ProfileRepository _repository;

  Future<Either<Failure, Mingler>> call(List<int> bytes, String contentType) => _repository.uploadPhoto(bytes, contentType);
}
