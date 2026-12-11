import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';

class SaveRecentSearchUseCase {
  const SaveRecentSearchUseCase(this._repository);

  final RecentSearchesRepository _repository;

  Future<void> call(String query) => _repository.add(query);
}
