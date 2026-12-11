import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/auth_identity.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/code_delivery.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/repositories/auth_repository.dart';

class RequestCodeUseCase {
  const RequestCodeUseCase(this._repository);

  final AuthRepository _repository;

  Future<Either<Failure, CodeDelivery>> call(AuthIdentity identity, AuthIntent intent) =>
      _repository.requestCode(identity, intent);
}
