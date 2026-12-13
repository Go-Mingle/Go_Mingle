import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/entities/legal_document.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/usecases/get_legal_document_use_case.dart';

part 'legal_cubit.freezed.dart';
part 'legal_state.dart';

/// Loads the Privacy Policy or the Terms of Service bundled with the app.
class LegalCubit extends Cubit<LegalState> {
  LegalCubit({required LegalKind kind, required GetLegalDocumentUseCase getDocument})
      : _kind = kind,
        _getDocument = getDocument,
        super(const LegalState.initial());

  final LegalKind _kind;
  final GetLegalDocumentUseCase _getDocument;

  Future<void> load() async {
    emit(const LegalState.loading());
    final result = await _getDocument(_kind);
    result.fold(
      (f) => emit(LegalState.failure(message: f.message)),
      (doc) => emit(LegalState.success(document: doc)),
    );
  }
}
