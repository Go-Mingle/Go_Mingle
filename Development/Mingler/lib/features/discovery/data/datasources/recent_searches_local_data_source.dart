import 'package:gomingle_customer_mobile/core/cache_client/cache_client.dart';

/// The last searches typed, kept on the device only (GM-10).
class RecentSearchesLocalDataSource {
  const RecentSearchesLocalDataSource(this._cache);

  static const _key = 'recent_searches';
  static const _max = 8;

  final CacheClient _cache;

  List<String> read() => [for (final s in _cache.read<List<dynamic>>(key: _key) ?? const <dynamic>[]) s.toString()];

  Future<void> add(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final list = [q, ...read().where((s) => s.toLowerCase() != q.toLowerCase())].take(_max).toList();
    _cache.write<List<dynamic>>(key: _key, value: list);
  }

  Future<void> clear() => _cache.delete<List<dynamic>>(key: _key);
}
