/// Input rules shared with the API (see the backend's MinglersService).
abstract final class GmValidators {
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final _mobile = RegExp(r'^(?:\+?92|0)?(3\d{9})$');
  static final _name = RegExp(r"^[\p{L}][\p{L} .'-]*$", unicode: true);

  /// A Pakistani mobile number in any common format, or null.
  /// "0300 1234567" / "300-1234567" / "+92 300 1234567" → "+923001234567".
  static String? normalisePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[\s()-]'), '');
    final m = _mobile.firstMatch(digits);
    return m == null ? null : '+92${m.group(1)}';
  }

  static bool isEmail(String raw) {
    final v = raw.trim();
    return v.length <= 120 && _email.hasMatch(v);
  }

  static bool isName(String raw) {
    final v = raw.trim();
    return v.length >= 2 && v.length <= 80 && _name.hasMatch(v);
  }

  static bool isCode(String raw) => RegExp(r'^\d{6}$').hasMatch(raw.trim());

  /// At least 18 on [today].
  static bool isAdult(DateTime dob, DateTime today) {
    final adultBy = DateTime(today.year - 18, today.month, today.day);
    return !dob.isAfter(adultBy) && dob.isAfter(DateTime(1900));
  }
}
