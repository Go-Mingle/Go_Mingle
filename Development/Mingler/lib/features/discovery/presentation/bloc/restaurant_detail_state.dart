part of 'restaurant_detail_cubit.dart';

@freezed
sealed class RestaurantDetailState with _$RestaurantDetailState {
  const factory RestaurantDetailState.initial() = RestaurantDetailInitial;
  const factory RestaurantDetailState.loading() = RestaurantDetailLoading;
  const factory RestaurantDetailState.success({required RestaurantDetail restaurant}) = RestaurantDetailSuccess;
  const factory RestaurantDetailState.failure({required String message, @Default(false) bool isNotFound}) = RestaurantDetailFailure;
}
