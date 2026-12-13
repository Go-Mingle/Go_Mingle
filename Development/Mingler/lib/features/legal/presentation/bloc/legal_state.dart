part of 'legal_cubit.dart';

@freezed
sealed class LegalState with _$LegalState {
  const factory LegalState.initial() = LegalInitial;
  const factory LegalState.loading() = LegalLoading;
  const factory LegalState.success({required LegalDocument document}) = LegalSuccess;
  const factory LegalState.failure({required String message}) = LegalFailure;
}
