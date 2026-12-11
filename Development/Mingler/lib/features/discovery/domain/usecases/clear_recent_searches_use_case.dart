import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';

class ClearRecentSearchesUseCase {
  const ClearRecentSearchesUseCase(this._repository);

  final RecentSearchesRepository _repository;

  Future<void> call() => _repository.clear();
}
