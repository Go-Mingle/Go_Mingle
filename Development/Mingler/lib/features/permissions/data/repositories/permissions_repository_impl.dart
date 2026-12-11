import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/permissions/domain/repositories/permissions_repository.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionsRepositoryImpl implements PermissionsRepository {
  const PermissionsRepositoryImpl();

  Future<Either<Failure, bool>> _ask(Permission p) async {
    try {
      return Right((await p.request()).isGranted);
    } on Exception {
      return const Left(LocationFailure(message: 'The permission could not be requested.'));
    }
  }

  @override
  Future<Either<Failure, bool>> requestLocation() => _ask(Permission.locationWhenInUse);

  @override
  Future<Either<Failure, bool>> requestNotifications() => _ask(Permission.notification);
}
