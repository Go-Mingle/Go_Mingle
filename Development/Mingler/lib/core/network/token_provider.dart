/// Where the API client reads and refreshes the signed-in Mingler's tokens.
/// Implemented by the auth feature's secure token store.
abstract class TokenProvider {
  Future<String?> readAccessToken();

  Future<String?> readRefreshToken();

  Future<void> saveTokens({required String accessToken, required String refreshToken});

  Future<void> clear();
}
