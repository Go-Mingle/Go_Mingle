import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/repositories/profile_repository.dart';

class RemovePhotoUseCase {
  const RemovePhotoUseCase(this._repository);

  final ProfileRepository _repository;

  Future<Either<Failure, Mingler>> call() => _repository.removePhoto();
}
