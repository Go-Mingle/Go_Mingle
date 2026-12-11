import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/entities/profile_changes.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/remove_photo_use_case.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/update_profile_use_case.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/usecases/upload_photo_use_case.dart';

part 'profile_cubit.freezed.dart';
part 'profile_state.dart';

/// Saves profile edits and the photo (GM-3). The page passes the result on to
/// the session so the whole app shows it at once.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({required UpdateProfileUseCase update, required UploadPhotoUseCase uploadPhoto, required RemovePhotoUseCase removePhoto})
      : _update = update,
        _uploadPhoto = uploadPhoto,
        _removePhoto = removePhoto,
        super(const ProfileState());

  final UpdateProfileUseCase _update;
  final UploadPhotoUseCase _uploadPhoto;
  final RemovePhotoUseCase _removePhoto;

  Future<void> save(ProfileChanges changes) => _run(() => _update(changes));

  Future<void> setPhoto(List<int> bytes, String contentType) => _run(() => _uploadPhoto(bytes, contentType));

  Future<void> removePhoto() => _run(_removePhoto.call);

  Future<void> _run(Future<Either<Failure, Mingler>> Function() action) async {
    emit(state.copyWith(status: ProfileStatus.loading, errorMessage: null, fieldErrors: const {}));
    final result = await action();
    result.fold(
      (f) => emit(state.copyWith(status: ProfileStatus.failure, errorMessage: f.message, fieldErrors: f is ServerFailure ? f.fields : const {})),
      (m) => emit(state.copyWith(status: ProfileStatus.success, mingler: m)),
    );
  }
}
