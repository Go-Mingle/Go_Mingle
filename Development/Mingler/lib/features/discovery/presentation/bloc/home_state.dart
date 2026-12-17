part of 'home_cubit.dart';

enum SectionStatus { initial, loading, success, failure }

/// The Home feed (Figma: Home): Happening Now, Curated for you, Near Me.
@freezed
abstract class HomeState with _$HomeState {
  const factory HomeState({
    @Default(SectionStatus.initial) SectionStatus status,
    GeoPoint? location,

    /// "Phase 8, Karachi": the area at [location], once known.
    String? placeLabel,
    @Default(false) bool isLocationOff,

    /// The interest chip under the search bar; null = All.
    String? interestId,
    @Default(TableWindow.today) TableWindow window,
    @Default(<InterestTableCard>[]) List<InterestTableCard> happening,
    @Default(<InterestTableCard>[]) List<InterestTableCard> curated,
    @Default(10) double radiusKm,
    @Default(<InterestTableCard>[]) List<InterestTableCard> nearby,
    @Default(<String>[]) List<String> myInterestIds,

    /// False when no interest table is open at all (for the chosen interest).
    @Default(true) bool anyOpen,
    String? errorMessage,
  }) = _HomeState;
}
