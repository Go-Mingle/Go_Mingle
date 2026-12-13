import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/sign_up_profile.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/register_use_case.dart';

part 'onboarding_cubit.freezed.dart';
part 'onboarding_state.dart';

class OnboardingCubit extends Cubit<OnboardingState> {
  /// [suggestedName]: the name Google gave, prefilled in the first step.
  OnboardingCubit({required String signupToken, required RegisterUseCase register, String? suggestedName})
      : _register = register,
        super(OnboardingState(signupToken: signupToken, fullName: suggestedName?.trim() ?? ''));

  final RegisterUseCase _register;

  void setName(String name) => emit(state.copyWith(fullName: name.trim().replaceAll(RegExp(r'\s+'), ' ')));

  void setDateOfBirth(DateTime dob) => emit(state.copyWith(dateOfBirth: dob));

  void setGender(String gender) => emit(state.copyWith(gender: gender));

  /// Adds or removes an interest, up to [max].
  void toggleInterest(String id, {int? max}) {
    final list = [...state.interestIds];
    if (list.contains(id)) {
      list.remove(id);
    } else if (max == null || list.length < max) {
      list.add(id);
    }
    emit(state.copyWith(interestIds: list));
  }

  void toggleRestriction(String value) {
    final list = [...state.restrictions];
    if (!list.remove(value)) list.add(value);
    emit(state.copyWith(restrictions: list));
  }

  void toggleCuisine(String value, {required int max}) {
    final list = [...state.favouriteCuisines];
    if (list.contains(value)) {
      list.remove(value);
    } else if (max == null || list.length < max) {
      list.add(value);
    }
    emit(state.copyWith(favouriteCuisines: list));
  }

  /// Creates the account with everything answered so far.
  Future<void> submit() async {
    final dob = state.dateOfBirth;
    if (dob == null || state.gender == null) return;
    emit(state.copyWith(status: OnboardingStatus.submitting, errorMessage: null, fieldErrors: const {}));
    final ymd = '${dob.year.toString().padLeft(4, '0')}-${dob.month.toString().padLeft(2, '0')}-${dob.day.toString().padLeft(2, '0')}';
    final result = await _register(
      state.signupToken,
      SignUpProfile(
        fullName: state.fullName,
        dateOfBirth: ymd,
        gender: state.gender!,
        interestIds: state.interestIds,
        restrictions: state.restrictions,
        favouriteCuisines: state.favouriteCuisines,
      ),
    );
    result.fold(
      (f) => emit(
        state.copyWith(
          status: OnboardingStatus.failure,
          errorMessage: f.message,
          fieldErrors: f is ServerFailure ? f.fields : const {},
        ),
      ),
      (m) => emit(state.copyWith(status: OnboardingStatus.success, mingler: m)),
    );
  }
}
