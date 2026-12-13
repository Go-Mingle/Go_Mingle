import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/restore_session_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/sign_out_use_case.dart';

part 'session_cubit.freezed.dart';
part 'session_state.dart';

/// App-scoped: the signed-in Mingler, a guest, or nobody. The router follows it.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required RestoreSessionUseCase restoreSession,
    required SignOutUseCase signOut,
    required AuthRepository repository,
  })  : _restoreSession = restoreSession,
        _signOut = signOut,
        super(const SessionState.initial()) {
    _expired = repository.sessionExpired.listen((_) {
      if (state is SessionAuthenticated) emit(const SessionState.unauthenticated());
    });
  }

  final RestoreSessionUseCase _restoreSession;
  final SignOutUseCase _signOut;
  late final StreamSubscription<void> _expired;

  Future<void> restore() async {
    emit(const SessionState.loading());
    final result = await _restoreSession();
    result.fold(
      (f) => emit(
        f is AuthFailure && f.isSuspended ? SessionState.suspended(reason: f.reason) : const SessionState.unauthenticated(),
      ),
      (m) => emit(SessionState.authenticated(mingler: m)),
    );
  }

  void signedIn(Mingler mingler) => emit(SessionState.authenticated(mingler: mingler));

  void startSignUp(String signupToken, {String? suggestedName}) =>
      emit(SessionState.signingUp(signupToken: signupToken, suggestedName: suggestedName));

  void registered(Mingler mingler) => emit(SessionState.authenticated(mingler: mingler, isNewAccount: true));

  /// The welcome and permission screens after sign-up are done.
  void welcomed() {
    final s = state;
    if (s is SessionAuthenticated) emit(SessionState.authenticated(mingler: s.mingler));
  }

  /// The profile changed (edit, photo): keep the session's copy current.
  void minglerUpdated(Mingler mingler) {
    final s = state;
    if (s is SessionAuthenticated) emit(SessionState.authenticated(mingler: mingler, isNewAccount: s.isNewAccount));
  }

  void continueAsGuest() => emit(const SessionState.guest());

  void suspended(String? reason) => emit(SessionState.suspended(reason: reason));

  /// Back to the welcome screen (from guest browsing or a suspension notice).
  void leave() => emit(const SessionState.unauthenticated());

  Future<void> signOut() async {
    await _signOut();
    emit(const SessionState.unauthenticated());
  }

  @override
  Future<void> close() async {
    await _expired.cancel();
    return super.close();
  }
}
