import 'package:gomingle_customer_mobile/features/discovery/domain/repositories/discovery_repository.dart';

class GetRecentSearchesUseCase {
  const GetRecentSearchesUseCase(this._repository);

  final RecentSearchesRepository _repository;

  List<String> call() => _repository.read();
}
