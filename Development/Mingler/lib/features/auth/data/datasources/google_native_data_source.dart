import 'dart:async';

import 'package:gomingle_customer_mobile/core/error/exceptions.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Google sign-in inside the app (GM-373): Android's own account sheet
/// (Credential Manager) over GoMingle, no browser. Gives back Google's ID
/// token, issued for GoMingle's web client so the API can check it.
class GoogleNativeDataSource {
  GoogleNativeDataSource({required String serverClientId, GoogleSignIn? signIn})
      : _serverClientId = serverClientId,
        _signIn = signIn ?? GoogleSignIn.instance;

  final String _serverClientId;
  final GoogleSignIn _signIn;
  Future<void>? _ready;

  Future<void> _init() => _ready ??= _signIn.initialize(serverClientId: _serverClientId);

  /// Throws [GoogleCancelledException] when the Mingler closes the sheet and
  /// [GoogleUnavailableException] when the phone cannot show it.
  Future<String> idToken() async {
    try {
      await _init();
      if (!_signIn.supportsAuthenticate()) throw const GoogleUnavailableException('unsupported');
      final account = await _signIn.authenticate();
      final token = account.authentication.idToken;
      // Forget the choice on the phone, so the next sign-in offers every account again.
      unawaited(_signIn.signOut().catchError((Object _) {}));
      if (token == null || token.isEmpty) throw const GoogleUnavailableException('no-token');
      return token;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) throw const GoogleCancelledException();
      _ready = null;
      throw GoogleUnavailableException(e.code.name);
    }
  }
}
