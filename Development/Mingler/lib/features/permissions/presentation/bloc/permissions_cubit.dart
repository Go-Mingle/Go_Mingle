import 'package:bloc/bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/permissions/domain/usecases/request_location_permission_use_case.dart';
import 'package:gomingle_customer_mobile/features/permissions/domain/usecases/request_notification_permission_use_case.dart';

part 'permissions_cubit.freezed.dart';

@freezed
sealed class PermissionsState with _$PermissionsState {
  const factory PermissionsState.initial() = PermissionsInitial;
  const factory PermissionsState.loading() = PermissionsLoading;

  /// The question was answered (granted or not); the flow moves on either way.
  const factory PermissionsState.success({required bool isGranted}) = PermissionsSuccess;
  const factory PermissionsState.failure({required String message}) = PermissionsFailure;
}

class PermissionsCubit extends Cubit<PermissionsState> {
  PermissionsCubit({required RequestLocationPermissionUseCase location, required RequestNotificationPermissionUseCase notifications})
      : _location = location,
        _notifications = notifications,
        super(const PermissionsState.initial());

  final RequestLocationPermissionUseCase _location;
  final RequestNotificationPermissionUseCase _notifications;

  Future<void> requestLocation() => _ask(_location.call);

  Future<void> requestNotifications() => _ask(_notifications.call);

  Future<void> _ask(Future<Either<Failure, bool>> Function() ask) async {
    emit(const PermissionsState.loading());
    final result = await ask();
    result.fold(
      (f) => emit(PermissionsState.failure(message: f.message)),
      (granted) => emit(PermissionsState.success(isGranted: granted)),
    );
  }

  void reset() => emit(const PermissionsState.initial());
}
