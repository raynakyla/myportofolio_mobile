import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

const experienceInk = Color(0xFF3D304F);

/// Static lighting shared by the collection header, body and translucent cards.
class ExperienceAurora extends StatelessWidget {
  const ExperienceAurora({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFF5D4ED),
          Color(0xFFEABDD7),
          Color(0xFFC9C5F4),
          Color(0xFFB9D3F5),
        ],
      ),
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.92, -0.72),
          radius: 0.84,
          colors: [Color(0xE9FFF0C2), Color(0x30F9F7FF), Color(0x00F9F7FF)],
        ),
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-1.1, 0.35),
            radius: 1,
            colors: [Color(0xA5777AB9), Color(0x00777AB9)],
          ),
        ),
        child: child,
      ),
    ),
  );
}

/// Only the editorial header samples the backdrop. Repeated rows use a tint
/// and a painted specular rim, leaving the underlying aurora visible.
class ExperienceGlass extends StatelessWidget {
  const ExperienceGlass({super.key, required this.child, this.frosted = false});

  final Widget child;
  final bool frosted;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    final surface = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xA8FFFFFF), Color(0x52F9F7FF), Color(0x72E4E2FF)],
          stops: [0, 0.52, 1],
        ),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x16564B81),
            blurRadius: 20,
            offset: Offset(0, 8),
            spreadRadius: -4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: CustomPaint(
          foregroundPainter: const _GlassEdge(),
          child: frosted
              ? BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: surface,
                )
              : surface,
        ),
      ),
    );
  }
}

class _GlassEdge extends CustomPainter {
  const _GlassEdge();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white,
          Color(0xBFFFFFFF),
          Color(0x48777AB9),
          Color(0xD5FFFAEC),
        ],
        stops: [0, 0.24, 0.68, 1],
      ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.8), const Radius.circular(21.2)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_GlassEdge oldDelegate) => false;
}
