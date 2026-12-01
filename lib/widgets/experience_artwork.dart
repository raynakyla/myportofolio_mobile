import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/experience.dart';

ImageProvider? experienceThumbnail(String? url, {int? maxDecodeSize}) {
  final uri = Uri.tryParse(url?.trim() ?? '');
  if (uri == null ||
      !uri.hasAuthority ||
      uri.host.isEmpty ||
      (uri.scheme != 'https' && uri.scheme != 'http')) {
    return null;
  }
  final source = NetworkImage(uri.toString());
  if (maxDecodeSize == null) return source;
  return ResizeImage(
    source,
    width: maxDecodeSize,
    height: maxDecodeSize,
    policy: ResizeImagePolicy.fit,
  );
}

class ExperienceArtwork extends StatelessWidget {
  const ExperienceArtwork({
    super.key,
    required this.experience,
    required this.image,
  });
  final ImageProvider? image;
  final Experience experience;

  @override
  Widget build(BuildContext context) {
    final provider = image;
    final fallback = Semantics(
      image: true,
      label: 'Abstract artwork, no thumbnail available',
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFB9D3F5), Color(0xFFC5B7DF), Color(0xFFF5D4ED)],
          ),
        ),
        child: CustomPaint(
          painter: OpalRibbon(variation: experience.category.index),
        ),
      ),
    );
    return provider == null
        ? fallback
        : Image(
            image: provider,
            fit: BoxFit.cover,
            semanticLabel: 'Thumbnail for ${experience.title}',
            frameBuilder: (_, child, frame, synchronous) =>
                frame != null || synchronous ? child : fallback,
            errorBuilder: (_, _, _) => fallback,
          );
  }
}

/// Intersecting elliptical ribbons with a directional pearl reflection.
class OpalRibbon extends CustomPainter {
  const OpalRibbon({this.variation = 0});
  final int variation;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width * 0.53, size.height * 0.52);
    final unit = math.min(size.width, size.height * 1.75);
    canvas.scale(unit);
    canvas.rotate(-0.68 + variation * 0.46);
    const rect = Rect.fromLTWH(-0.48, -0.19, 0.96, 0.38);
    final paint = Paint()..style = PaintingStyle.stroke;
    const sheen = SweepGradient(
      colors: [
        Color(0xFFC1B8EC),
        Color(0xFFFFF0C2),
        Color(0xFFFAF8FF),
        Color(0xFF8583B8),
        Color(0xFFB9D3F5),
        Color(0xFFFCF9FF),
        Color(0xFFC1B8EC),
      ],
    );
    for (var i = 0; i < 4; i++) {
      canvas.rotate(0.30 + variation * 0.12);
      paint
        ..strokeWidth = 0.049
        ..shader = sheen.createShader(rect);
      canvas.drawOval(rect, paint);
      paint
        ..shader = null
        ..strokeWidth = 0.006
        ..color = const Color(0xBBFFFFFF);
      canvas.drawOval(rect.inflate(0.020), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(OpalRibbon oldDelegate) =>
      oldDelegate.variation != variation;
}
