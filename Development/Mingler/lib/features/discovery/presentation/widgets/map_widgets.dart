import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

/// Map tiles: OpenStreetMap's standard tiles (no API key needed), shown with
/// the app's package name as required by the tile usage policy.
TileLayer gmTileLayer(BuildContext context) => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.gomingle.customer',
      maxZoom: 19,
    );

/// A restaurant pin (Figma: Explore pins).
class MapPin extends StatelessWidget {
  const MapPin({required this.isSelected, super.key});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final fill = isSelected ? c.brand : c.bgInverse;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: c.shadow, blurRadius: 8, offset: const Offset(0, 3))],
          ),
          child: Center(
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(color: isSelected ? c.onBrand : c.bgPrimary, shape: BoxShape.circle),
            ),
          ),
        ),
        CustomPaint(size: const Size(12, 8), painter: _PinTail(fill)),
      ],
    );
  }
}

class _PinTail extends CustomPainter {
  _PinTail(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PinTail oldDelegate) => oldDelegate.color != color;
}

/// The © OpenStreetMap credit the tiles require.
class MapAttribution extends StatelessWidget {
  const MapAttribution({super.key});

  @override
  Widget build(BuildContext context) => const SimpleAttributionWidget(source: Text('OpenStreetMap contributors'));
}
