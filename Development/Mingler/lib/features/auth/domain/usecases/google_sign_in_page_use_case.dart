import 'package:gomingle_customer_mobile/features/auth/domain/repositories/auth_repository.dart';

/// The browser page for "Continue with Google".
class GoogleSignInPageUseCase {
  const GoogleSignInPageUseCase(this._repository);

  final AuthRepository _repository;

  Uri call(String state) => _repository.googleSignInPage(state);
}
