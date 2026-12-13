import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:url_launcher/url_launcher.dart';

/// Legal copy with its `[label](url)` links. The two documents link to each
/// other inside the app and email addresses open the mail app; any other web
/// address is shown as plain text, so the Mingler never leaves the app.
class LegalText extends StatefulWidget {
  const LegalText(this.text, {required this.style, super.key});

  final String text;
  final TextStyle style;

  static final _link = RegExp(r'\[([^\]]+)\]\(((?:https://|mailto:)[^)\s]+)\)');

  /// Where a link goes: another legal page, an email, or nowhere.
  static String? routeFor(String url) {
    if (url.startsWith('https://') && url.endsWith('/privacy')) return AppRoutes.privacy;
    if (url.startsWith('https://') && url.endsWith('/terms')) return AppRoutes.terms;
    return null;
  }

  @override
  State<LegalText> createState() => _LegalTextState();
}

class _LegalTextState extends State<LegalText> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
    final c = context.gm;
    final link = widget.style.copyWith(color: c.brand, fontWeight: FontWeight.w600, decoration: TextDecoration.underline, decorationColor: c.brand);
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in LegalText._link.allMatches(widget.text)) {
      if (m.start > last) spans.add(TextSpan(text: widget.text.substring(last, m.start)));
      final label = m.group(1)!;
      final url = m.group(2)!;
      final route = LegalText.routeFor(url);
      VoidCallback? onTap;
      if (route != null) {
        onTap = () => context.push(route);
      } else if (url.startsWith('mailto:')) {
        onTap = () => launchUrl(Uri.parse(url));
      }
      if (onTap == null) {
        spans.add(TextSpan(text: label));
      } else {
        final r = TapGestureRecognizer()..onTap = onTap;
        _recognizers.add(r);
        spans.add(TextSpan(text: label, style: link, recognizer: r));
      }
      last = m.end;
    }
    if (last < widget.text.length) spans.add(TextSpan(text: widget.text.substring(last)));
    return Text.rich(TextSpan(children: spans), style: widget.style);
  }
}
