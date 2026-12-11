part of 'explore_cubit.dart';

/// The map (Figma: Explore): restaurants in view, the selected pin.
@freezed
abstract class ExploreState with _$ExploreState {
  const factory ExploreState({
    @Default(SectionStatus.initial) SectionStatus status,
    GeoPoint? location,
    @Default(false) bool isLocationOff,
    @Default(<RestaurantCard>[]) List<RestaurantCard> restaurants,
    String? selectedId,
    String? errorMessage,
  }) = _ExploreState;

  const ExploreState._();

  RestaurantCard? get selected => restaurants.where((r) => r.id == selectedId).firstOrNull;
}
