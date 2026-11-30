import 'package:myportofolio_mobile/widgets/experience_artwork.dart';

import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/widgets/experience_glass.dart';

class ExperienceCard extends StatelessWidget {
  const ExperienceCard({
    super.key,
    required this.experience,
    required this.onOpen,
  });

  final Experience experience;
  final ValueChanged<String> onOpen;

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
    final thumbnail = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ExperienceArtwork(
        experience: experience,
        image: experienceThumbnail(experience.thumbnail),
      ),
    );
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
              'View details',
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
        // The API validates every collection UUID before creating a card.
        onTap: () => onOpen(experience.id!),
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
