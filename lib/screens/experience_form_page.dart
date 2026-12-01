import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:myportofolio_mobile/auth/auth_navigation.dart';
import 'package:myportofolio_mobile/auth/auth_state.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/models/experience_data.dart';
import 'package:myportofolio_mobile/theme/portfolio_colors.dart';
import 'package:myportofolio_mobile/widgets/experience_summary_dialog.dart';
import 'package:myportofolio_mobile/widgets/experience_glass.dart';
import 'package:myportofolio_mobile/widgets/portfolio_drawer.dart';
import 'package:myportofolio_mobile/widgets/portfolio_glass_button.dart';

class ExperienceFormPage extends StatefulWidget {
  const ExperienceFormPage({super.key});

  @override
  State<ExperienceFormPage> createState() => _ExperienceFormPageState();
}

class _ExperienceFormPageState extends State<ExperienceFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _thumbnailController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  ExperienceCategory? _category;
  bool _isOngoing = true;
  bool _attemptedSave = false;
  bool _saving = false;
  late bool _checkingEntry;

  @override
  void initState() {
    super.initState();
    // Named routes can also be opened directly, outside Home and the drawer.
    _checkingEntry = !context.read<AuthState>().isLoggedIn;
    if (_checkingEntry) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final allowed = await ensureLoggedIn(context);
        if (!mounted) return;
        if (allowed) {
          setState(() => _checkingEntry = false);
        } else {
          await openPortfolioDestination(context, PortfolioDestination.home);
        }
      });
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _titleController,
      _descriptionController,
      _thumbnailController,
      _startController,
      _endController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onFormChanged() {
    if (_attemptedSave) _formKey.currentState!.validate();
  }

  void _setOngoing(bool value) {
    final clearEnd = value && _endController.text.isNotEmpty;
    setState(() {
      _isOngoing = value;
    });
    if (clearEnd) {
      // Clearing the controller triggers onChanged, including revalidation.
      _endController.clear();
    } else {
      _onFormChanged();
    }
  }

  String? _requiredText(String? value, String label) {
    return value == null || value.trim().isEmpty ? '$label is required.' : null;
  }

  String? _validateThumbnail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    final host = uri?.host ?? '';
    final labels = host.split('.');
    final domainLabel = RegExp(
      r'^[a-zA-Z0-9\u00a1-\uffff](?:[a-zA-Z0-9\u00a1-\uffff-]{0,61}[a-zA-Z0-9\u00a1-\uffff])?$',
    );
    var validHost =
        host == 'localhost' ||
        host.contains(':') || // Uri parsing already validates IPv6 syntax.
        (labels.length > 1 && labels.every(domainLabel.hasMatch));
    if (RegExp(r'^[0-9.]+$').hasMatch(host)) {
      validHost =
          labels.length == 4 &&
          labels.every((label) {
            final number = int.tryParse(label);
            return number != null && number >= 0 && number <= 255;
          });
    }
    if (text.runes.length > 200 ||
        RegExp(r'\s').hasMatch(text) ||
        uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        !validHost ||
        (uri.hasPort && uri.port > 65535)) {
      return 'Enter a valid HTTP or HTTPS URL of up to 200 characters.';
    }
    return null;
  }

  // DateTime normalizes impossible dates; compare components to reject them.
  DateTime? _parseDate(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2})$')
        .firstMatch(value.trim());
    if (match == null) return null;
    final parts = [for (var i = 1; i <= 5; i++) int.parse(match.group(i)!)];
    if (parts[0] < 1) return null;
    final date = DateTime.utc(parts[0], parts[1], parts[2], parts[3], parts[4]);
    if (date.year != parts[0] ||
        date.month != parts[1] ||
        date.day != parts[2] ||
        date.hour != parts[3] ||
        date.minute != parts[4]) {
      return null;
    }
    return date;
  }

  String? _validateDate(String? value, {bool isEnd = false}) {
    if (isEnd && _isOngoing) return null;
    if (value == null || value.trim().isEmpty) {
      return isEnd
          ? 'Enter an end date or mark the experience as ongoing.'
          : null;
    }
    final date = _parseDate(value);
    if (date == null) return 'Enter a valid UTC date using YYYY-MM-DD HH:mm.';
    final start = _parseDate(_startController.text);
    if (isEnd && start != null && date.isBefore(start)) {
      return 'End date must be on or after the start date.';
    }
    return null;
  }

  Future<void> _pickDateTime(TextEditingController controller) async {
    final current = _parseDate(controller.text) ?? DateTime.now().toUtc();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      helpText: 'Select date (UTC)',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: 'Select time (UTC)',
    );
    if (time == null || !mounted) return;
    String two(int value) => value.toString().padLeft(2, '0');
    controller.text =
        '${date.year.toString().padLeft(4, '0')}-'
        '${two(date.month)}-${two(date.day)} ${two(time.hour)}:${two(time.minute)}';
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (_saving || ModalRoute.of(context)?.isCurrent != true) return;
    _attemptedSave = true;
    final form = _formKey.currentState!;
    if (!form.validate()) {
      // Read the errors from this validation pass without validating again.
      final firstInvalidField = form.fields.firstWhere(
        (field) => field.hasError,
      );
      Scrollable.ensureVisible(
        firstInvalidField.context,
        alignment: 0.15,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 250),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final thumbnail = _thumbnailController.text.trim();
    final draft = ExperienceDraft(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category!,
      thumbnail: thumbnail.isEmpty ? null : thumbnail,
      startedAt: _parseDate(_startController.text),
      endedAt: _isOngoing ? null : _parseDate(_endController.text),
    );
    final auth = context.read<AuthState>();
    final api = context.read<ApiClient>();
    setState(() => _saving = true);
    try {
      final wasSignedIn = auth.isLoggedIn;
      if (!await ensureLoggedIn(context) || !mounted) return;
      if (!wasSignedIn) {
        _notify('Signed in. Select Save experience to submit your draft.');
        return;
      }
      final token = auth.token;
      if (token == null) return;
      final Experience saved;
      try {
        saved = await api.createExperience(
          Experience.fromDraft(draft),
          token: token,
        );
      } on ApiException catch (error) {
        if (error.kind == ApiFailureKind.invalidToken) {
          auth.invalidateSession(token);
          if (!mounted) return;
          if (auth.isLoggedIn) {
            _notify(
              'Your session changed. Review your draft and select Save experience.',
            );
          } else {
            _notify('Your session has expired. Please sign in again.');
            if (await ensureLoggedIn(context) && mounted) {
              _notify(
                'Signed in. Select Save experience to submit your draft.',
              );
            }
          }
        } else if (mounted) {
          _notify(switch (error.kind) {
            ApiFailureKind.validation => 'The server rejected these fields. Review your entries and try again.',
            ApiFailureKind.forbidden =>
              'You do not have permission to add experiences.',
            ApiFailureKind.connection => 'The connection was interrupted. Your experience may already be saved. Check the collection before retrying.',
            ApiFailureKind.invalidResponse => 'The save confirmation could not be read. Check the collection before retrying.',
            _ => 'The server could not confirm the save. Check the collection before retrying.',
          });
        }
        return;
      }
      if (!mounted) return;
      _attemptedSave = false;
      form.reset();
      for (final controller in [
        _titleController,
        _descriptionController,
        _thumbnailController,
        _startController,
        _endController,
      ]) {
        controller.clear();
      }
      setState(() {
        _category = null;
        _isOngoing = true;
        _saving = false;
      });
      final openList = await showDialog<bool>(
        context: context,
        builder: (_) => ExperienceSummaryDialog(experience: saved),
      );
      if (mounted && openList == true) {
        await openPortfolioDestination(
          context,
          PortfolioDestination.experiences,
        );
      }
    } finally {
      if (mounted && _saving) setState(() => _saving = false);
    }
  }

  Widget _dateField({required bool isEnd}) {
    final enabled = !_saving && (!isEnd || !_isOngoing);
    final controller = isEnd ? _endController : _startController;
    return TextFormField(
      key: ValueKey(isEnd ? 'ended_at' : 'started_at'),
      controller: controller,
      enabled: enabled,
      style: TextStyle(
        color: enabled ? PortfolioColors.ink : PortfolioColors.muted,
      ),
      keyboardType: TextInputType.datetime,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: isEnd ? 'End date · UTC' : 'Start date · UTC',
        hintText: 'YYYY-MM-DD HH:mm',
        helperText: isEnd && _isOngoing
            ? 'Ongoing experiences have no end date.'
            : isEnd
            ? 'YYYY-MM-DD HH:mm in UTC.'
            : 'Optional · YYYY-MM-DD HH:mm in UTC.',
        suffixIcon: IconButton(
          tooltip: isEnd ? 'Choose end date' : 'Choose start date',
          onPressed: enabled ? () => _pickDateTime(controller) : null,
          icon: const Icon(Icons.calendar_month_outlined),
        ),
      ),
      validator: (value) => _validateDate(value, isEnd: isEnd),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingEntry) {
      return const Scaffold(body: ExperienceAurora(child: SizedBox.expand()));
    }
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    final theme = Theme.of(context);
    return PopScope(
      canPop: !_saving,
      child: ExperienceAurora(
        child: Theme(
          data: theme.copyWith(
            inputDecorationTheme: theme.inputDecorationTheme.copyWith(
              fillColor: const Color(0x69F9F7FF),
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            drawer: _saving
                ? null
                : const PortfolioDrawer(
                    currentDestination: PortfolioDestination.experience,
                  ),
            appBar: AppBar(
              leading: _saving ? const SizedBox.shrink() : const BackButton(),
              actions: [if (!_saving) const DrawerButton()],
              title: const Text('Experience Studio'),
              titleTextStyle: const TextStyle(
                fontFamily: 'Playfair Display',
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: PortfolioColors.ink,
              ),
              toolbarHeight: isNarrow ? 72 : 88,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              foregroundColor: PortfolioColors.mauve,
              elevation: 0,
            ),
            body: SizedBox.expand(
              child: SafeArea(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    isNarrow ? 16 : 28,
                    isNarrow ? 16 : 24,
                    isNarrow ? 16 : 28,
                    40,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: ExperienceGlass(
                        frosted: true,
                        child: Padding(
                          padding: EdgeInsets.all(isNarrow ? 20 : 40),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: PortfolioColors.yellow,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: Colors.white),
                                ),
                                child: const Icon(
                                  Icons.work_outline_rounded,
                                  color: Color(0xFF765621),
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'A new chapter.',
                                style: TextStyle(
                                  fontFamily: 'Playfair Display',
                                  fontSize: isNarrow ? 30 : 40,
                                  fontWeight: FontWeight.w600,
                                  height: 1.2,
                                  color: PortfolioColors.ink,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Capture a meaningful moment in your journey. '
                                'Title, story, and category are required.',
                                style: TextStyle(
                                  color: PortfolioColors.muted,
                                  fontSize: 16,
                                  height: 1.6,
                                ),
                              ),
                              const SizedBox(height: 32),
                              Form(
                                key: _formKey,
                                // Revalidate on edits after Save, not on every rebuild.
                                onChanged: _onFormChanged,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const _FormSectionTitle(
                                      'Experience details',
                                    ),
                                    const SizedBox(height: 20),
                                    TextFormField(
                                      key: const ValueKey('title'),
                                      controller: _titleController,
                                      enabled: !_saving,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                        labelText: 'Experience title *',
                                        hintText: 'Campus event coordinator',
                                        helperText: 'Up to 255 characters.',
                                      ),
                                      validator: (value) {
                                        final required = _requiredText(
                                          value,
                                          'Title',
                                        );
                                        if (required != null) return required;
                                        return value!.trim().runes.length > 255
                                            ? 'Title must be 255 characters or fewer.'
                                            : null;
                                      },
                                    ),
                                    const SizedBox(height: 24),
                                    TextFormField(
                                      key: const ValueKey('description'),
                                      controller: _descriptionController,
                                      enabled: !_saving,
                                      minLines: 4,
                                      maxLines: 8,
                                      keyboardType: TextInputType.multiline,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      decoration: const InputDecoration(
                                        labelText: 'Your story *',
                                        alignLabelWithHint: true,
                                        hintText: 'What did you do and learn?',
                                      ),
                                      validator: (value) =>
                                          _requiredText(value, 'Story'),
                                    ),
                                    const SizedBox(height: 24),
                                    DropdownButtonFormField<ExperienceCategory>(
                                      key: const ValueKey('category'),
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Category *',
                                      ),
                                      items: [
                                        for (final category
                                            in ExperienceCategory.values)
                                          DropdownMenuItem(
                                            value: category,
                                            child: Text(category.label),
                                          ),
                                      ],
                                      onChanged: _saving
                                          ? null
                                          : (value) => setState(
                                              () => _category = value,
                                            ),
                                      validator: (value) => value == null
                                          ? 'Choose a category.'
                                          : null,
                                    ),
                                    const SizedBox(height: 24),
                                    TextFormField(
                                      key: const ValueKey('thumbnail'),
                                      controller: _thumbnailController,
                                      enabled: !_saving,
                                      keyboardType: TextInputType.url,
                                      textInputAction: TextInputAction.next,
                                      autocorrect: false,
                                      decoration: const InputDecoration(
                                        labelText: 'Thumbnail URL',
                                        helperText:
                                            'Optional HTTP or HTTPS link.',
                                        hintText: 'https://example.com/experience.jpg',
                                      ),
                                      validator: _validateThumbnail,
                                    ),
                                    const SizedBox(height: 24),
                                    const _FormSectionTitle('Timeline'),
                                    const SizedBox(height: 20),
                                    _dateField(isEnd: false),
                                    const SizedBox(height: 16),
                                    SwitchListTile.adaptive(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 4,
                                          ),
                                      tileColor: const Color(0x46F9F7FF),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18),
                                        side: const BorderSide(
                                          color: Color(0xBFFFFFFF),
                                        ),
                                      ),
                                      title: const Text(
                                        'This experience is ongoing',
                                      ),
                                      subtitle: const Text(
                                        'Turn off to enter an end date.',
                                      ),
                                      value: _isOngoing,
                                      onChanged: _saving ? null : _setOngoing,
                                    ),
                                    const SizedBox(height: 16),
                                    _dateField(isEnd: true),
                                    const SizedBox(height: 32),
                                    PortfolioGlassButton(
                                      capsule: true,
                                      label: _saving
                                          ? 'Saving experience…'
                                          : 'Save experience',
                                      icon: _saving
                                          ? Icons.hourglass_top_rounded
                                          : Icons.check_rounded,
                                      onPressed: _saving ? null : _save,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormSectionTitle extends StatelessWidget {
  const _FormSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontFamily: 'Playfair Display',
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: PortfolioColors.roseInk,
      ),
    );
  }
}
