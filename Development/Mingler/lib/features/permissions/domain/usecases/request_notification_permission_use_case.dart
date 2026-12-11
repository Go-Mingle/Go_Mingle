import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/permissions/domain/repositories/permissions_repository.dart';

class RequestNotificationPermissionUseCase {
  const RequestNotificationPermissionUseCase(this._repository);

  final PermissionsRepository _repository;

  Future<Either<Failure, bool>> call() => _repository.requestNotifications();
}
