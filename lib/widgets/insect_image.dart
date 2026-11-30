import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/constants.dart';

/// Muestra la imagen según su origen:
///  - 'assets/...'  → imagen local (datos de ejemplo)
///  - 'https://...' → foto de Supabase (con caché)
///  - vacío         → placeholder con el emoji del orden
class InsectImage extends StatelessWidget {
  final String imageUrl;
  final String orderType;
  final double emojiSize;

  const InsectImage({
    super.key,
    required this.imageUrl,
    required this.orderType,
    this.emojiSize = 56,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl.startsWith('assets/')) {
      return Image.asset(
        imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    if (imageUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        placeholder: (_, __) => _placeholder(),
        errorWidget: (_, __, ___) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    final color = kOrderColor[orderType] ?? kOrderColor['Otros']!;
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.5), color],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        kOrderEmoji[orderType] ?? '🐛',
        style: TextStyle(fontSize: emojiSize),
      ),
    );
  }
}
