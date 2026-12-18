import 'package:flutter/material.dart';

import '../models/product.dart';

/// Widget logo resmi Prelove.id dengan fallback aman.
class PreloveLogo extends StatelessWidget {
  const PreloveLogo({
    super.key,
    this.size = 44,
    this.borderRadius = 12,
    this.zoom = 1.22,
  });

  final double size;
  final double borderRadius;
  final double zoom;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: PreloveColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Transform.scale(
        scale: zoom,
        child: Image.asset(
          'assets/images/prelove_logo.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Icon(
            Icons.recycling_rounded,
            color: PreloveColors.primary,
            size: size * 0.58,
          ),
        ),
      ),
    );
  }
}
