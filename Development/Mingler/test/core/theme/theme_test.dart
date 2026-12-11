import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gomingle_customer_mobile/core/cache_client/cache_client.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

class _MemoryCache implements CacheClient {
  final Map<String, Object> values = {};

  @override
  T? read<T extends Object>({required String key}) {
    final value = values[key];
    return value is T ? value : null;
  }

  @override
  void write<T extends Object>({required String key, required T value}) => values[key] = value;

  @override
  Future<void> delete<T extends Object>({required String key}) async => values.remove(key);

  @override
  Future<void> clear() async => values.clear();

  @override
  Future<void> close() async {}
}

void main() {
  test('both themes carry the design tokens', () {
    final dark = GoMingleTheme.dark();
    final light = GoMingleTheme.light();
    expect(dark.extension<GmColors>(), GmColors.dark);
    expect(light.extension<GmColors>(), GmColors.light);
    expect(dark.scaffoldBackgroundColor, const Color(0xFF14102A));
    expect(dark.colorScheme.primary, const Color(0xFFFF6F5A));
    expect(dark.textTheme.bodyLarge?.fontFamily, GoMingleTheme.bodyFont);
  });

  test('the theme mode starts dark and is remembered', () {
    final cache = _MemoryCache();
    expect(ThemeController(cache: cache).value, ThemeMode.dark);
    ThemeController(cache: cache).setMode(ThemeMode.light);
    expect(cache.values[ThemeController.cacheKey], 'light');
    expect(ThemeController(cache: cache).value, ThemeMode.light);
    cache.values[ThemeController.cacheKey] = 'neon';
    expect(ThemeController(cache: cache).value, ThemeMode.dark);
  });
}
