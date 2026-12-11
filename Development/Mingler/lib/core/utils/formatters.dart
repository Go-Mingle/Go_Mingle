import 'package:intl/intl.dart';

/// Display formats shared by the screens.
abstract final class GmFormat {
  static final _price = NumberFormat.decimalPattern('en_US');

  /// 8000 → "Rs 8,000".
  static String price(num pkr) => 'Rs ${_price.format(pkr.round())}';

  /// 0.24 → "0.2 km", 12.0 → "12 km".
  static String distance(double km) {
    final rounded = (km * 10).round() / 10;
    return '${rounded == rounded.roundToDouble() ? rounded.toStringAsFixed(0) : rounded.toStringAsFixed(1)} km';
  }

  /// "2026-10-24" → "Sat, Oct 24".
  static String day(String ymd) {
    final d = DateTime.tryParse(ymd);
    return d == null ? ymd : DateFormat('EEE, MMM d', 'en_US').format(d);
  }

  /// "19:30" → "7:30 PM".
  static String time(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return hhmm;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return hhmm;
    return DateFormat('h:mm a', 'en_US').format(DateTime(2000, 1, 1, h, m));
  }

  /// "19:30" + 90 minutes → "7:30 PM – 9:00 PM".
  static String timeRange(String start, int? minutes) {
    if (minutes == null) return time(start);
    final parts = start.split(':');
    final h = int.tryParse(parts.first) ?? 0;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final end = DateTime(2000, 1, 1, h, m).add(Duration(minutes: minutes));
    return '${time(start)} – ${DateFormat('h:mm a', 'en_US').format(end)}';
  }
}
