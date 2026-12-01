import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/experience_detail_content.dart';
import 'package:myportofolio_mobile/widgets/experience_glass.dart';
import 'package:myportofolio_mobile/widgets/portfolio_drawer.dart';

class ExperienceDetailPage extends StatefulWidget {
  const ExperienceDetailPage({
    super.key,
    required this.experienceId,
    required this.apiClient,
  });

  final String experienceId;
  final ApiClient apiClient;

  @override
  State<ExperienceDetailPage> createState() => _ExperienceDetailPageState();
}

class _ExperienceDetailPageState extends State<ExperienceDetailPage> {
  late Future<Experience> _detail;

  Future<Experience> _fetch() =>
      widget.apiClient.getExperience(widget.experienceId);

  @override
  void initState() {
    super.initState();
    _detail = _fetch();
  }

  @override
  void didUpdateWidget(ExperienceDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.experienceId != oldWidget.experienceId ||
        widget.apiClient != oldWidget.apiClient) {
      _detail = _fetch();
    }
  }

  void _returnToCollection() {
    final detailRoute = ModalRoute.of(context);
    // A closing drawer may still have a local history entry on this route.
    Navigator.of(context)
        .popUntil((route) => route.isFirst || route != detailRoute);
  }

  @override
  Widget build(BuildContext context) {
    final currentRequest = _detail;
    const toolbarHeight = 64.0;
    final topInset = MediaQuery.paddingOf(context).top + toolbarHeight;
    final gutter = ((MediaQuery.sizeOf(context).width - 1024) / 2).clamp(
      12.0,
      double.infinity,
    );
    void reload() {
      // Multiple activations before the next frame share the replacement.
      if (_detail != currentRequest) return;
      setState(() {
        _detail = _fetch();
        // An immediate HTTP failure can precede FutureBuilder's next frame.
        _detail.ignore();
      });
    }

    return ExperienceAurora(
      child: FutureBuilder<Experience>(
        future: currentRequest,
        builder: (context, snapshot) {
          final loading = snapshot.connectionState != ConnectionState.done;
          return Scaffold(
            backgroundColor: Colors.transparent,
            extendBodyBehindAppBar: true,
            drawer: PortfolioDrawer(
              currentDestination: PortfolioDestination.experiences,
              onReselect: _returnToCollection,
            ),
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              leadingWidth: gutter + 48,
              toolbarHeight: toolbarHeight,
              leading: Align(
                alignment: Alignment.centerRight,
                child: _GlassControl(
                  icon: Icons.arrow_back_rounded,
                  label: 'Back to experiences',
                  onPressed: _returnToCollection,
                ),
              ),
              actions: [
                _GlassControl(
                  icon: Icons.refresh_rounded,
                  label: 'Refresh experience',
                  onPressed: loading ? null : reload,
                ),
                const SizedBox(width: 8),
                Builder(
                  builder: (context) => _GlassControl(
                    icon: Icons.menu_rounded,
                    label: 'Open navigation',
                    onPressed: Scaffold.of(context).openDrawer,
                  ),
                ),
                SizedBox(width: gutter),
              ],
            ),
            body: SafeArea(
              top: false,
              child: loading || snapshot.hasError
                  ? Padding(
                      padding: EdgeInsets.only(top: topInset),
                      child: _RequestState(
                        loading: loading,
                        error: snapshot.error,
                        retry: reload,
                        back: _returnToCollection,
                      ),
                    )
                  : ExperienceDetailContent(
                      experience: snapshot.requireData,
                      topInset: topInset,
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _GlassControl extends StatelessWidget {
  const _GlassControl({
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => ExperienceGlass(
    child: IconButton(
      tooltip: label,
      icon: Icon(icon),
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(48),
        foregroundColor: experienceInk,
        focusColor: const Color(0x66777AB9),
        hoverColor: const Color(0x32777AB9),
      ),
    ),
  );
}

class _RequestState extends StatelessWidget {
  const _RequestState({
    required this.loading,
    required this.error,
    required this.retry,
    required this.back,
  });
  final bool loading;
  final Object? error;
  final VoidCallback retry;
  final VoidCallback back;

  @override
  Widget build(BuildContext context) {
    final kind = error is ApiException ? (error as ApiException).kind : null;
    final (heading, message) = switch (kind) {
      ApiFailureKind.notFound => (
        'Experience not found',
        'This entry may have been removed from the collection.',
      ),
      ApiFailureKind.connection => (
        'Connection interrupted',
        'Check your connection and try again.',
      ),
      ApiFailureKind.invalidResponse || ApiFailureKind.validation => (
        'Unable to read this experience',
        'The response could not be displayed. Try loading the entry again.',
      ),
      _ => (
        "Couldn't load this experience",
        'The server could not provide this entry. Please try again.',
      ),
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: ExperienceGlass(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    loading
                        ? Icons.auto_stories_outlined
                        : Icons.info_outline_rounded,
                    color: experienceInk,
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    header: true,
                    child: Text(
                      loading ? 'Loading experience…' : heading,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Playfair Display',
                        color: experienceInk,
                        fontSize: 24,
                      ),
                    ),
                  ),
                  if (!loading) ...[
                    const SizedBox(height: 8),
                    Text(message, textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: retry,
                          style: FilledButton.styleFrom(
                            backgroundColor: experienceInk,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Try again'),
                        ),
                        TextButton(
                          onPressed: back,
                          child: const Text('Return to collection'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
