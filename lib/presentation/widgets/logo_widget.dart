import 'package:flutter/material.dart';

class MovaaLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final Color? color;
  final Color? textColor;

  const MovaaLogo({
    super.key,
    this.size = 90,
    this.showText = true,
    this.color,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final txtColor = textColor ?? Colors.white;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Brand Logo Circle Icon
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.15),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 2.5,
            ),
          ),
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  'M',
                  style: TextStyle(
                    fontSize: size * 0.48,
                    fontWeight: FontWeight.w900,
                    color: txtColor,
                    fontFamily: 'Inter',
                  ),
                ),
                Positioned(
                  top: size * 0.12,
                  right: size * 0.14,
                  child: Icon(
                    Icons.auto_awesome,
                    size: size * 0.22,
                    color: const Color(0xFFFF6B9A),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (showText) ...[
          SizedBox(height: size * 0.2),
          Text(
            'MOVAA',
            style: TextStyle(
              fontSize: size * 0.32,
              fontWeight: FontWeight.bold,
              letterSpacing: 4.0,
              color: txtColor,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Beauty.',
                style: TextStyle(
                  fontSize: size * 0.16,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFFF6B9A),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'Booked.',
                style: TextStyle(
                  fontSize: size * 0.16,
                  fontWeight: FontWeight.w500,
                  color: txtColor.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
