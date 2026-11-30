import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/widgets/experience_glass.dart';

class ExperienceCard extends StatelessWidget {
  const ExperienceCard({
    super.key,
    required this.experience,
    required this.onPreview,
  });

  final Experience experience;
  final ValueChanged<Experience> onPreview;

  String _dates(BuildContext context) {
    final format = MaterialLocalizations.of(context).formatMonthYear;
    final start = experience.startedAt;
    final end = experience.endedAt;
    if (start == null && end == null) return 'Dates unavailable';
    if (start == null) return 'Until ${format(end!)}';
    if (end == null) return 'Since ${format(start)}';
    return '${format(start)} – ${format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final thumbnail = _Thumbnail(experience: experience);
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              experience.category.label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF57446A),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: experience.isOngoing
                    ? const Color(0xB0FFF0C2)
                    : const Color(0x85F9F7FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                child: Text(
                  experience.isOngoing ? 'Ongoing' : 'Completed',
                  style: const TextStyle(fontSize: 12, color: experienceInk),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          experience.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Playfair Display',
            fontWeight: FontWeight.w600,
            color: experienceInk,
            fontSize: 23,
            height: 1.18,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          experience.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: experienceInk, height: 1.4),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 20,
          runSpacing: 6,
          children: [
            Text(
              _dates(context),
              style: const TextStyle(color: Color(0xFF50425F), fontSize: 13),
            ),
            const Text(
              'Read preview',
              style: TextStyle(
                color: Color(0xFF483459),
                decoration: TextDecoration.underline,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ],
    );
    return ExperienceGlass(
      child: InkWell(
        onTap: () => onPreview(experience),
        focusColor: const Color(0x42777AB9),
        hoverColor: const Color(0x24777AB9),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 500) {
                return Row(
                  children: [
                    SizedBox(width: 178, height: 138, child: thumbnail),
                    const SizedBox(width: 24),
                    Expanded(child: copy),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 104, child: thumbnail),
                  const SizedBox(height: 14),
                  copy,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.experience});
  final Experience experience;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(experience.thumbnail?.trim() ?? '');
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child:
          uri != null &&
              (uri.scheme == 'https' || uri.scheme == 'http') &&
              uri.host.isNotEmpty
          ? Image.network(
              uri.toString(),
              fit: BoxFit.cover,
              semanticLabel: 'Thumbnail for ${experience.title}',
              frameBuilder: (_, child, frame, synchronous) =>
                  frame != null || synchronous ? child : fallback,
              errorBuilder: (_, _, _) => fallback,
            )
          : fallback,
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
