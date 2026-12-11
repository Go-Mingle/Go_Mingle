part of 'search_cubit.dart';

/// Search (Figma: Search & Filters): recent searches, then tables and
/// restaurants matching the text as it is typed.
@freezed
abstract class SearchState with _$SearchState {
  const factory SearchState({
    @Default('') String query,
    @Default(<String>[]) List<String> recent,
    @Default(SectionStatus.initial) SectionStatus status,
    @Default(<InterestTableCard>[]) List<InterestTableCard> tables,
    @Default(<RestaurantCard>[]) List<RestaurantCard> restaurants,
    @Default(<String>[]) List<String> cuisines,
    String? errorMessage,
  }) = _SearchState;

  const SearchState._();

  bool get hasNoResults => status == SectionStatus.success && tables.isEmpty && restaurants.isEmpty;
}
