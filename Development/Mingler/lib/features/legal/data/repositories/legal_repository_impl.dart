import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/legal/data/datasources/legal_local_data_source.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/entities/legal_document.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/repositories/legal_repository.dart';

class LegalRepositoryImpl implements LegalRepository {
  LegalRepositoryImpl(this._local);

  final LegalLocalDataSource _local;
  final _cache = <LegalKind, LegalDocument>{};

  @override
  Future<Either<Failure, LegalDocument>> load(LegalKind kind) async {
    final cached = _cache[kind];
    if (cached != null) return Right(cached);
    try {
      return Right(_cache[kind] = await _local.load(kind));
    } on Object {
      return const Left(CacheFailure(message: 'This page could not be opened. Try again.'));
    }
  }
}
