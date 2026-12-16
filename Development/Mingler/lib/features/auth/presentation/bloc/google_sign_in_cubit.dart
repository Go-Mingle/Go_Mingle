import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gomingle_customer_mobile/core/error/failures.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/verification_result.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/collect_google_sign_in_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/google_sign_in_page_use_case.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/usecases/sign_in_with_google_use_case.dart';

part 'google_sign_in_cubit.freezed.dart';
part 'google_sign_in_state.dart';

/// Opens a URL in a tab inside the app; false when nothing could open it.
typedef UrlOpener = Future<bool> Function(Uri url);

/// "Continue with Google", kept inside the app.
///
/// First Android's own Google account sheet (GM-373): no browser at all.
/// Only on a phone that cannot show it (no Google Play services, or the build
/// is not registered with Google), Google opens in a tab inside GoMingle with
/// a random state, and the app collects the result for that state from the
/// API every couple of seconds and whenever it comes back to the foreground.
class GoogleSignInCubit extends Cubit<GoogleSignInState> {
  GoogleSignInCubit({
    required SignInWithGoogleUseCase signIn,
    required GoogleSignInPageUseCase page,
    required CollectGoogleSignInUseCase collect,
    required UrlOpener open,
    Random? random,
    this.pollEvery = const Duration(seconds: 2),
    this.giveUpAfter = const Duration(minutes: 5),
  })  : _signIn = signIn,
        _page = page,
        _collect = collect,
        _open = open,
        _random = random ?? Random.secure(),
        super(const GoogleSignInState.idle());

  final SignInWithGoogleUseCase _signIn;
  final GoogleSignInPageUseCase _page;
  final CollectGoogleSignInUseCase _collect;
  final UrlOpener _open;
  final Random _random;
  final Duration pollEvery;
  final Duration giveUpAfter;

  String? _state;
  Timer? _timer;
  DateTime? _startedAt;
  bool _checking = false;

  String _newState() => base64Url.encode(List<int>.generate(32, (_) => _random.nextInt(256))).replaceAll('=', '');

  Future<void> start() async {
    _stop();
    emit(const GoogleSignInState.working());
    final result = await _signIn();
    if (isClosed) return;
    final failure = result.getLeft().toNullable();
    if (failure is AuthFailure && failure.code == 'GOOGLE_NATIVE_UNAVAILABLE') return _startInTab();
    if (failure is AuthFailure && failure.code == 'GOOGLE_CANCELLED') return emit(const GoogleSignInState.idle());
    result.fold((f) => emit(_failureState(f)), (r) => emit(_resultState(r)));
  }

  GoogleSignInState _failureState(Failure f) =>
      f is AuthFailure && f.isSuspended ? GoogleSignInState.suspended(reason: f.reason) : GoogleSignInState.failure(message: f.message);

  GoogleSignInState _resultState(VerificationResult r) => switch (r) {
        SignedIn(:final mingler) => GoogleSignInState.signedIn(mingler: mingler),
        NeedsProfile(:final signupToken, :final suggestedName) =>
          GoogleSignInState.needsProfile(signupToken: signupToken, suggestedName: suggestedName),
      };

  /// The fallback: Google in a tab inside the app, result collected from the API.
  Future<void> _startInTab() async {
    final state = _newState();
    final opened = await _open(_page(state));
    if (!opened) {
      emit(const GoogleSignInState.failure(message: 'Google sign-in could not be opened. Try again, or use your mobile number or email.'));
      return;
    }
    _state = state;
    _startedAt = DateTime.now();
    emit(const GoogleSignInState.waiting());
    _timer = Timer.periodic(pollEvery, (_) => check());
  }

  /// Looks for the result now (the app also calls this when it comes back to the foreground).
  Future<void> check() async {
    final state = _state;
    if (state == null || _checking) return;
    if (_startedAt != null && DateTime.now().difference(_startedAt!) > giveUpAfter) {
      _stop();
      emit(const GoogleSignInState.failure(message: 'Google sign-in took too long. Try again.'));
      return;
    }
    _checking = true;
    final result = await _collect(state);
    _checking = false;
    if (_state != state || isClosed) return;
    result.fold(
      (f) {
        // A network blip while the Mingler is in the browser is not an answer: keep waiting.
        if (f is NetworkFailure) return;
        _stop();
        emit(_failureState(f));
      },
      (r) {
        if (r == null) return;
        _stop();
        emit(_resultState(r));
      },
    );
  }

  /// The Mingler closed the waiting sheet.
  void cancel() {
    _stop();
    emit(const GoogleSignInState.idle());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _state = null;
  }

  @override
  Future<void> close() {
    _stop();
    return super.close();
  }
}
