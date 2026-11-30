import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/widgets/experience_artwork.dart';
import 'package:myportofolio_mobile/widgets/experience_glass.dart';

class ExperienceDetailContent extends StatelessWidget {
  const ExperienceDetailContent({
    super.key,
    required this.experience,
    required this.topInset,
  });
  final Experience experience;
  final double topInset;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 800;
      final width = math.min(constraints.maxWidth, 1080.0);
      final decodeWidth = (width * MediaQuery.devicePixelRatioOf(context))
          .ceil()
          .clamp(1, 1600);
      final image = experienceThumbnail(
        experience.thumbnail,
        maxDecodeSize: decodeWidth,
      );
      final story = ExperienceGlass(
        frosted: true,
        child: Padding(
          padding: EdgeInsets.all(wide ? 28 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Heading('The Story'),
              const SizedBox(height: 12),
              Text(
                experience.description.isEmpty
                    ? 'No description provided.'
                    : experience.description,
                style: const TextStyle(
                  color: experienceInk,
                  fontSize: 16,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      );
      final details = _Details(experience: experience);
      return Stack(
        children: [
          if (image != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: math.min(constraints.maxHeight, 680.0),
              child: ExcludeSemantics(
                child: ClipRect(
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x66FFFFFF),
                        Color(0x58FFFFFF),
                        Color(0x00FFFFFF),
                      ],
                      stops: [0, 0.66, 1],
                    ).createShader(bounds),
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(
                        sigmaX: 22,
                        sigmaY: 22,
                        tileMode: TileMode.clamp,
                      ),
                      child: Image(
                        image: image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            top: topInset,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                wide ? 36 : 16,
                8,
                wide ? 36 : 16,
                36,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1024),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Hero(experience: experience, image: image, wide: wide),
                      const SizedBox(height: 16),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: story),
                            const SizedBox(width: 28),
                            Expanded(flex: 2, child: details),
                          ],
                        )
                      else ...[
                        story,
                        const SizedBox(height: 22),
                        details,
                      ],
                      const SizedBox(height: 22),
                      const Divider(color: Color(0x55777AB9)),
                      const SizedBox(height: 8),
                      const Text('Reference UUID', style: _label),
                      SelectableText(
                        experience.id!,
                        style: const TextStyle(
                          color: experienceInk,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

const _label = TextStyle(
  color: Color(0xFF584665),
  fontWeight: FontWeight.w700,
  fontSize: 13,
);

class _Hero extends StatelessWidget {
  const _Hero({
    required this.experience,
    required this.image,
    required this.wide,
  });
  final Experience experience;
  final ImageProvider? image;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final height = wide ? 286.0 : 234.0;
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: height,
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.elliptical(64, 48),
            ),
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                stops: [0, 0.59, 1],
              ).createShader(bounds),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExperienceArtwork(experience: experience, image: image),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: wide
                            ? Alignment.centerLeft
                            : Alignment.bottomCenter,
                        end: wide ? Alignment.centerRight : Alignment.topCenter,
                        colors: const [
                          Color(0xFFF6E8F3),
                          Color(0xEDF6E8F3),
                          Color(0x00F6E8F3),
                        ],
                        stops: wide
                            ? const [0, 0.43, 0.8]
                            : const [0, 0.30, 0.62],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              wide ? 34 : 12,
              wide ? 74 : 156,
              wide ? 32 : 12,
              8,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: wide ? 0.57 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(experience.category.label, style: _label),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: const Color(0xDAFFF0C2),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            child: Text(
                              experience.isOngoing ? 'Ongoing' : 'Completed',
                              style: const TextStyle(
                                color: experienceInk,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      header: true,
                      child: Text(
                        experience.title,
                        style: TextStyle(
                          fontFamily: 'Playfair Display',
                          fontSize: wide
                              ? 46
                              : MediaQuery.sizeOf(context).width < 360
                              ? 24
                              : 32,
                          fontWeight: FontWeight.w600,
                          height: 1.12,
                          color: experienceInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: 'Playfair Display',
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: experienceInk,
      ),
    ),
  );
}

class _Details extends StatelessWidget {
  const _Details({required this.experience});
  final Experience experience;

  String _utc(BuildContext context, DateTime value) {
    final utc = value.toUtc();
    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatFullDate(utc);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(utc),
      alwaysUse24HourFormat: true,
    );
    return '$date · $time UTC';
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Heading('Timeline'),
        const SizedBox(height: 14),
        _Fact(
          label: 'Start date',
          value: experience.startedAt == null
              ? 'Not recorded'
              : _utc(context, experience.startedAt!),
        ),
        _Fact(
          label: 'End date',
          value: experience.endedAt == null
              ? 'Open-ended'
              : _utc(context, experience.endedAt!),
        ),
        const Divider(color: Color(0x55777AB9)),
        _Fact(label: 'Stars', value: '${experience.starCount}'),
        _Fact(
          label: 'Anonymous star state',
          value: experience.isStarred ? 'Starred' : 'Unstarred',
        ),
      ],
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _label),
        Text(value, style: const TextStyle(color: experienceInk, fontSize: 15)),
      ],
    ),
  );
}
