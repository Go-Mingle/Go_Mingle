import 'package:freezed_annotation/freezed_annotation.dart';

part 'list_state.freezed.dart';

/// "See all" lists: every table of a Home section, or every restaurant nearby.
@freezed
sealed class ListState<T> with _$ListState<T> {
  const factory ListState.initial() = ListInitial<T>;
  const factory ListState.loading() = ListLoading<T>;
  const factory ListState.success({required List<T> items}) = ListSuccess<T>;
  const factory ListState.failure({required String message}) = ListFailure<T>;
}
