import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';

/// A remote photo, loaded lazily and cached, with a quiet placeholder.
class GmNetworkImage extends StatelessWidget {
  const GmNetworkImage({
    required this.url,
    this.width,
    this.height,
    this.radius = GmRadius.m,
    this.icon = Icons.restaurant_rounded,
    super.key,
  });

  final String? url;
  final double? width;
  final double? height;
  final double radius;

  /// Shown when there is no photo.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final placeholder = ColoredBox(
      color: c.bgTertiary,
      child: Center(child: Icon(icon, color: c.contentTertiary, size: 28)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: url == null || url!.isEmpty
            ? placeholder
            : CachedNetworkImage(
                imageUrl: url!,
                fit: BoxFit.cover,
                fadeInDuration: const Duration(milliseconds: 200),
                placeholder: (_, __) => ColoredBox(color: c.bgTertiary),
                errorWidget: (_, __, ___) => placeholder,
              ),
      ),
    );
  }
}
