import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/theme/portfolio_colors.dart';
import 'package:myportofolio_mobile/widgets/portfolio_glass_button.dart';
import 'package:myportofolio_mobile/widgets/experience_glass.dart';

class ExperienceSummaryDialog extends StatelessWidget {
  const ExperienceSummaryDialog({super.key, required this.experience});

  final Experience experience;

  String _formatUtc(DateTime value) {
    final date = value.toUtc();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-'
        '${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)} UTC';
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(28);
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
      backgroundColor: const Color(0xDCF0E7F6),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      title: const Text(
        'Experience saved.',
        style: TextStyle(
          fontFamily: 'Playfair Display',
          color: experienceInk,
          fontSize: 26,
          fontWeight: FontWeight.w600,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      content: SizedBox(
        width: 592,
        child: SingleChildScrollView(
          key: const ValueKey('summary_scroll'),
          child: ExperienceGlass(
            frosted: true,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SummaryField(
                    name: 'title',
                    label: 'Experience title',
                    value: experience.title,
                  ),
                  _SummaryField(
                    name: 'description',
                    label: 'Your story',
                    value: experience.description,
                  ),
                  _SummaryField(
                    name: 'category',
                    label: 'Category',
                    value: experience.category.label,
                  ),
                  _SummaryField(
                    name: 'thumbnail',
                    label: 'Thumbnail URL',
                    value: experience.thumbnail ?? 'Not provided',
                  ),
                  _SummaryField(
                    name: 'started_at',
                    label: 'Start date',
                    value: experience.startedAt == null
                        ? 'Not provided'
                        : _formatUtc(experience.startedAt!),
                  ),
                  _SummaryField(
                    name: 'is_ongoing',
                    label: 'Ongoing',
                    value: experience.isOngoing ? 'Yes' : 'No',
                  ),
                  _SummaryField(
                    name: 'star_count',
                    label: 'Stars',
                    value: experience.starCount.toString(),
                  ),
                  _SummaryField(
                    name: 'id',
                    label: 'Reference UUID',
                    value: experience.id!,
                  ),
                  _SummaryField(
                    name: 'is_starred',
                    label: 'Starred by you',
                    value: experience.isStarred ? 'Yes' : 'No',
                  ),
                  _SummaryField(
                    name: 'ended_at',
                    label: 'End date',
                    value: experience.endedAt == null
                        ? 'Open-ended'
                        : _formatUtc(experience.endedAt!),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.all(16),
      actions: [
        PortfolioGlassButton(
          label: 'View experiences',
          icon: Icons.auto_stories_outlined,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _SummaryField extends StatelessWidget {
  const _SummaryField({
    required this.name,
    required this.label,
    required this.value,
  });

  final String name;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: PortfolioColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            key: ValueKey('summary_$name'),
            style: const TextStyle(
              color: PortfolioColors.ink,
              fontFamily: 'DM Sans',
              fontSize: 15,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}
