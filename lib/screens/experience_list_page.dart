import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/experience_card.dart';
import 'package:myportofolio_mobile/widgets/experience_glass.dart';
import 'package:myportofolio_mobile/widgets/portfolio_drawer.dart';

class ExperienceListPage extends StatefulWidget {
  const ExperienceListPage({super.key, required this.apiClient});
  final ApiClient apiClient;

  @override
  State<ExperienceListPage> createState() => _ExperienceListPageState();
}

class _ExperienceListPageState extends State<ExperienceListPage> {
  late Future<List<Experience>> _experiences;
  Future<List<Experience>>? _pending;

  Future<List<Experience>> _load() {
    final request = widget.apiClient.getExperiences();
    _pending = request;
    return request.whenComplete(() {
      if (identical(_pending, request)) _pending = null;
    });
  }

  @override
  void initState() {
    super.initState();
    _experiences = _load();
  }

  @override
  void didUpdateWidget(covariant ExperienceListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.apiClient != widget.apiClient) _experiences = _load();
  }

  Future<void> _refresh() async {
    if (_pending == null) {
      final updated = _load();
      setState(() {
        _experiences = updated;
      });
    }
    try {
      await _experiences;
    } on Exception {
      // FutureBuilder presents a retry while the pull indicator settles.
    }
  }

  void _preview(Experience entry) {
    showDialog<void>(
      context: context,
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => AlertDialog(
        scrollable: true,
        semanticLabel: 'Experience preview',
        title: Text(
          entry.title,
          style: const TextStyle(fontFamily: 'Playfair Display'),
        ),
        content: Text(entry.description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close preview'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExperienceAurora(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        drawer: const PortfolioDrawer(
          currentDestination: PortfolioDestination.experiences,
        ),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: experienceInk,
          leading: const BackButton(),
          actions: [
            IconButton(
              tooltip: 'Refresh experiences',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Open navigation',
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu_rounded),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: FutureBuilder<List<Experience>>(
                future: _experiences,
                builder: (context, snapshot) {
                  final waiting =
                      snapshot.connectionState != ConnectionState.done;
                  final entries = snapshot.data ?? const <Experience>[];
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        const SliverPadding(
                          padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
                          sliver: SliverToBoxAdapter(
                            child: _CollectionHeader(),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                          sliver:
                              waiting || snapshot.hasError || entries.isEmpty
                              ? SliverToBoxAdapter(
                                  child: _CollectionStatus(
                                    loading: waiting,
                                    retry: snapshot.hasError ? _refresh : null,
                                  ),
                                )
                              : SliverList.separated(
                                  itemCount: entries.length,
                                  itemBuilder: (_, index) => ExperienceCard(
                                    key: ValueKey(entries[index].id),
                                    experience: entries[index],
                                    onPreview: _preview,
                                  ),
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 14),
                                ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CollectionHeader extends StatelessWidget {
  const _CollectionHeader();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final large = width >= 700;
    return ExperienceGlass(
      frosted: true,
      child: Stack(
        children: [
          Positioned(
            right: large ? 26 : -56,
            top: large ? -28 : -64,
            width: large ? 230 : 150,
            height: 200,
            child: const ExcludeSemantics(
              child: CustomPaint(painter: OpalRibbon()),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: large ? 36 : 20,
              vertical: large ? 32 : 22,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'A CURATED JOURNEY',
                  style: TextStyle(
                    color: experienceInk,
                    fontSize: 11,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Semantics(
                  header: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Experiences.',
                      style: TextStyle(
                        fontFamily: 'Playfair Display',
                        fontSize: large ? 56 : 38,
                        height: 1.14,
                        color: experienceInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                const Text(
                  'Little moments, meaningful milestones.',
                  style: TextStyle(
                    color: experienceInk,
                    fontSize: 15,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CollectionStatus extends StatelessWidget {
  const _CollectionStatus({required this.loading, this.retry});
  final bool loading;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Semantics(
        label: 'Loading experiences',
        liveRegion: true,
        child: ExperienceGlass(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final fraction in [0.28, 0.66, 0.48])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: FractionallySizedBox(
                      widthFactor: fraction,
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(
                          color: const Color(0x46777AB9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    return ExperienceGlass(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              retry == null
                  ? Icons.auto_stories_outlined
                  : Icons.cloud_off_outlined,
              color: experienceInk,
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              header: true,
              child: Text(
                retry == null
                    ? 'A new chapter awaits.'
                    : "Couldn't load experiences.",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Playfair Display',
                  color: experienceInk,
                  fontWeight: FontWeight.w600,
                  fontSize: 24,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              retry == null
                  ? 'There are no experiences to explore yet.'
                  : 'Check your connection and try again.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: experienceInk),
            ),
            if (retry != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: retry,
                style: FilledButton.styleFrom(
                  backgroundColor: experienceInk,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
