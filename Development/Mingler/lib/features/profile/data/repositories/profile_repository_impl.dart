import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/core/network/guard.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/entities/profile_changes.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._remote);

  final ProfileRemoteDataSource _remote;

  @override
  Future<Either<Failure, Mingler>> update(ProfileChanges changes) => guard(() async => (await _remote.update(changes.toMap())).toEntity());

  @override
  Future<Either<Failure, Mingler>> uploadPhoto(List<int> bytes, String contentType) =>
      guard(() async => (await _remote.uploadPhoto(bytes, contentType)).toEntity());

  @override
  Future<Either<Failure, Mingler>> removePhoto() => guard(() async => (await _remote.removePhoto()).toEntity());
}
