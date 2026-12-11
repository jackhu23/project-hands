import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../cloud/cloud_backend.dart';
import '../models.dart';
import '../plan_rules.dart';
import '../profile/photo_source.dart';
import '../theme.dart';
import '../todays_plan.dart';
import '../widgets/dashed_border.dart';
import '../widgets/line_icon.dart';
import 'ot_shell.dart';
import 'plan_editor.dart';
import 'web_parts.dart';

const _checkIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M20 6L9 17l-5-5"/></svg>';

/// What Add Patient hands to Patient added: the Create Patient result, so
/// the one-time setup PIN needs no second fetch and is gone on reload.
typedef AddedPatient = ({PatientProfile profile, String setupPin, Plan? plan});

final _dateFormat = DateFormat('MM/dd/yyyy');

// Level 1, as the W3 spec says; the Plan editor's own Add Plan item starts
// at Level 2 (W4).
final _startingPlan = Plan(
  weekdays: {1, 2, 3, 4, 5, 6, 7},
  items: const [
    (exercise: balloonTouch, difficultyLevel: 1, trials: 10, runs: 1),
  ],
);

/// W3 Add Patient: the Patient profile and an optional starting Plan. Saving
/// creates the Patient and opens Patient added. [unsaved] says whether there
/// is anything typed that leaving would lose.
class AddPatientPage extends StatefulWidget {
  const AddPatientPage({
    super.key,
    required this.backend,
    required this.photoSource,
    required this.unsaved,
    required this.onAdded,
  });

  final CloudBackend backend;
  final PhotoSource photoSource;
  final ValueNotifier<bool> unsaved;

  /// Called with the new Patient ID before the Patient list reloads.
  final ValueChanged<String> onAdded;

  @override
  State<AddPatientPage> createState() => _AddPatientPageState();
}

class _AddPatientPageState extends State<AddPatientPage> {
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  final _birthdayFocus = FocusNode();
  final _planFocus = FocusNode();
  DateTime? _birthday;
  DateTime _start = _today();
  Uint8List? _photo;
  bool _planOn = true;
  Plan _plan = _startingPlan;
  bool _busy = false;

  String? _nameError;
  String? _birthdayError;
  String? _planError;
  String? _saveError;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void initState() {
    super.initState();
    _name.addListener(_edited);
  }

  @override
  void dispose() {
    widget.unsaved.value = false;
    _name.dispose();
    _nameFocus.dispose();
    _birthdayFocus.dispose();
    _planFocus.dispose();
    super.dispose();
  }

  void _edited() => widget.unsaved.value = true;

  Future<void> _choosePhoto() async {
    try {
      final photo = await widget.photoSource.chooseFromGallery();
      if (photo != null && mounted) {
        setState(() => _photo = photo);
        _edited();
      }
    } on Object {
      if (mounted) setState(() => _saveError = "Couldn't use that photo.");
    }
  }

  Future<DateTime?> _pick(DateTime initial, DateTime first, DateTime last) =>
      showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: first,
        lastDate: last,
      );

  Future<void> _submit() async {
    final name = _name.text.trim();
    final birthday = _birthday;
    setState(() {
      _nameError = name.length < 2
          ? 'Enter their full name.'
          : name.length > 80
          ? 'Full name can be at most 80 characters.'
          : null;
      _birthdayError = birthday == null ? 'Enter their birthday.' : null;
      _planError = _planOn && !planIsValid(_plan)
          ? (_plan.weekdays.isEmpty
                ? 'Pick at least one Plan day.'
                : 'Check every Plan item.')
          : null;
      _saveError = null;
    });
    // Focus goes to the first error, so a keyboard or screen reader finds it.
    if (_nameError != null) return _nameFocus.requestFocus();
    if (birthday == null) return _birthdayFocus.requestFocus();
    if (_planError != null) return _planFocus.requestFocus();
    final reload = OtShell.reloader(context);
    final router = GoRouter.of(context);
    setState(() => _busy = true);
    try {
      final created = await widget.backend.createPatient(
        fullName: name,
        birthday: birthday,
        startDate: _start,
        photo: _photo,
        plan: _planOn ? _plan : null,
      );
      final id = created.profile.patientId;
      final AddedPatient added = (
        profile: created.profile,
        setupPin: created.setupPin,
        plan: _planOn ? _plan : null,
      );
      widget.onAdded(id);
      await reload();
      widget.unsaved.value = false;
      router.go('/patients/$id/added', extra: added);
    } on CloudException {
      if (mounted) {
        setState(
          () => _saveError =
              "Couldn't save. Check your connection and try again.",
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _error(String? text, {FocusNode? focus}) => text == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Focus(
            focusNode: focus,
            canRequestFocus: focus != null,
            skipTraversal: true,
            child: Semantics(
              liveRegion: true,
              child: Text(text, style: HandsText.webError),
            ),
          ),
        );

  @override
  Widget build(BuildContext context) {
    final today = _today();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('NEW PATIENT', style: HandsText.webEyebrow),
                  Semantics(
                    header: true,
                    child: Text('Add Patient', style: HandsText.webTitle),
                  ),
                ],
              ),
            ),
            Text('Fields marked * are required', style: HandsText.webHint),
          ],
        ),
        WebCard(
          padding: const EdgeInsets.all(28),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 28,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 18,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Patient details',
                        style: HandsText.webStateTitle.copyWith(fontSize: 24),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        WebField(
                          'Full name',
                          required: true,
                          TextField(
                            controller: _name,
                            focusNode: _nameFocus,
                            style: HandsText.webInput,
                            decoration: webInputDecoration().copyWith(
                              // Out of the semantics label, as in search.
                              hint: ExcludeSemantics(
                                child: Text(
                                  'First and last name',
                                  style: HandsText.webHint,
                                ),
                              ),
                            ),
                          ),
                        ),
                        _error(_nameError),
                      ],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 16,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              PickerField(
                                'Birthday',
                                required: true,
                                focusNode: _birthdayFocus,
                                text: _birthday == null
                                    ? 'mm/dd/yyyy'
                                    : _dateFormat.format(_birthday!),
                                icon: calendarIcon,
                                onTap: () async {
                                  final d = await _pick(
                                    _birthday ?? DateTime(1950),
                                    DateTime(1900),
                                    // In the past, so not today.
                                    DateTime(
                                      today.year,
                                      today.month,
                                      today.day - 1,
                                    ),
                                  );
                                  if (d == null) return;
                                  setState(() => _birthday = d);
                                  _edited();
                                },
                              ),
                              _error(_birthdayError),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              PickerField(
                                'Start date',
                                text: _dateFormat.format(_start),
                                icon: calendarIcon,
                                onTap: () async {
                                  final d = await _pick(
                                    _start,
                                    DateTime(2000),
                                    DateTime(
                                      today.year + 1,
                                      today.month,
                                      today.day,
                                    ),
                                  );
                                  if (d == null) return;
                                  setState(() => _start = d);
                                  _edited();
                                },
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Defaults to today',
                                style: HandsText.webHint,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // shortcut: Choose file only, no drag and drop, no 5 MB limit
              // or square crop; add them with the real photo upload (#77).
              CustomPaint(
                foregroundPainter: DashedBorder(),
                child: Container(
                  width: 300,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: HandsColors.zebra,
                    borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
                  ),
                  child: Column(
                    spacing: 12,
                    children: [
                      ListenableBuilder(
                        listenable: _name,
                        builder: (_, _) =>
                            Avatar(name: _name.text, photo: _photo, size: 140),
                      ),
                      Text('Add a photo', style: HandsText.webLabel),
                      Text(
                        'Helps Patients recognise their own tablet. They can '
                        'change it later.',
                        style: HandsText.webHint.copyWith(fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                      OutlinedButton(
                        onPressed: _busy ? null : _choosePhoto,
                        child: Text('Choose file', style: HandsText.webLabel),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        WebCard(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: 'Starting Plan'),
                            TextSpan(
                              text: ' (optional)',
                              style: HandsText.webHint,
                            ),
                          ],
                        ),
                        style: HandsText.webStateTitle.copyWith(fontSize: 24),
                      ),
                    ),
                  ),
                  Text('Set a starting Plan', style: HandsText.webLabel),
                  const SizedBox(width: 12),
                  Switch(
                    value: _planOn,
                    onChanged: (on) {
                      setState(() => _planOn = on);
                      _edited();
                    },
                  ),
                ],
              ),
              if (_planOn) ...[
                Text(
                  "Set it now so it's ready the first time they open the "
                  'tablet. You can change it any time.',
                  style: HandsText.webHint.copyWith(fontSize: 14),
                ),
                PlanEditor(
                  initial: _startingPlan,
                  onChanged: (plan) {
                    setState(() => _plan = plan);
                    _edited();
                  },
                ),
                _error(_planError, focus: _planFocus),
              ],
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: HandsColors.panel,
            borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: "Next, you'll get a "),
                    TextSpan(text: 'Patient ID', style: HandsText.webLabel),
                    const TextSpan(text: ' and '),
                    TextSpan(text: 'Setup PIN', style: HandsText.webLabel),
                    const TextSpan(text: ' to pair their tablet.'),
                  ],
                ),
                style: HandsText.webHint,
              ),
              if (_saveError != null)
                Semantics(
                  liveRegion: true,
                  child: Text(_saveError!, style: HandsText.webError),
                ),
              if (_busy)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () {
                        widget.unsaved.value = false;
                        context.go('/');
                      },
                child: Text('Cancel', style: HandsText.webLabel),
              ),
              Opacity(
                opacity: _busy ? 0.6 : 1,
                child: GradientButton(
                  label: 'Add Patient',
                  icon: arrowIcon,
                  onPressed: _busy ? null : _submit,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// W3 Patient added: the new Patient ID and setup PIN, and how to pair.
/// [added] is what Add Patient handed over; without it (a reload or a link)
/// the PIN is not shown, as it is shown once.
class PatientAddedPage extends StatelessWidget {
  const PatientAddedPage({super.key, required this.patientId, this.added});

  final String patientId;
  final AddedPatient? added;

  @override
  Widget build(BuildContext context) {
    // The list may not have the new Patient yet, if reloading it failed.
    final row = OtShell.of(context).patients
        .where((p) => p.profile.patientId == patientId)
        .firstOrNull;
    final added = this.added;
    final p = added?.profile ?? row?.profile;
    if (p == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/');
      });
      return const SizedBox.shrink();
    }
    final plan = added != null ? added.plan : row?.planHistory.lastOrNull?.plan;
    final pin = added?.setupPin;
    final paired = row?.paired ?? false;
    final id = patientId;
    final runs = plan?.items.fold(0, (n, i) => n + i.runs) ?? 0;
    Widget tile(String label, String value) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: HandsColors.white,
          borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: HandsText.webEyebrow),
            Text(
              value,
              style: HandsText.webTitle.copyWith(
                fontSize: 46,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: HandsGradients.brandButton,
            borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
          ),
          child: Row(
            spacing: 14,
            children: [
              Container(
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  color: HandsColors.onTealFill,
                  shape: BoxShape.circle,
                ),
                child: lineIcon(_checkIcon, HandsColors.white, 28),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      'PATIENT ADDED',
                      style: HandsText.webEyebrow.copyWith(
                        color: HandsColors.white,
                      ),
                    ),
                    Text(
                      p.fullName,
                      style: HandsText.webTitle.copyWith(
                        color: HandsColors.white,
                      ),
                    ),
                    Text(
                      'Starts ${DateFormat.yMMMd().format(p.startDate)} · '
                      '${plan == null ? 'No Plan yet' : 'Starting Plan set'}',
                      style: HandsText.webInfo.copyWith(
                        color: HandsColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              tile('PATIENT ID', id),
              tile(
                'SETUP PIN',
                pin == null
                    ? '••• •••'
                    : '${pin.substring(0, 3)} ${pin.substring(3)}',
              ),
            ],
          ),
        ),
        if (pin == null)
          Text(
            'The setup PIN is shown once, when a Patient is added. Open '
            'their Profile to show it again, or use Reset PIN for a new one.',
            style: HandsText.webHint,
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 20,
          children: [
            Expanded(
              child: WebCard(
                padding: const EdgeInsets.all(28),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 24,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 16,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Pair their tablet',
                              style: HandsText.webStateTitle.copyWith(
                                fontSize: 24,
                              ),
                            ),
                          ),
                          for (final (n, (title, sub)) in const [
                            (
                              'Open HANDS on their tablet',
                              'The setup screen appears the first time.',
                            ),
                            (
                              'Type the Patient ID and Setup PIN',
                              'Use the large number pad on screen.',
                            ),
                            (
                              'Check the name, then tap Pair',
                              "The tablet shows their Today's plan right away.",
                            ),
                          ].indexed)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 12,
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: HandsColors.tealDeep,
                                  child: Text(
                                    '${n + 1}',
                                    style: HandsText.webLabel.copyWith(
                                      color: HandsColors.white,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(title, style: HandsText.webLabel),
                                      Text(sub, style: HandsText.webHint),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          // shortcut: no Print setup card. Flutter web draws
                          // to a canvas, so window.print would print the
                          // whole app; add a print stylesheet page instead.
                        ],
                      ),
                    ),
                    ExcludeSemantics(child: _TabletIllustration(id)),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 300,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  WebCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        Text('TABLET STATUS', style: HandsText.webEyebrow),
                        Row(
                          spacing: 12,
                          children: [
                            if (paired)
                              lineIcon(_checkIcon, HandsColors.tealDeep, 20)
                            else
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  value: 0.25,
                                  strokeWidth: 3,
                                ),
                              ),
                            // shortcut: read when the page opens, not polled
                            // every 5 s; poll once the cloud backend is
                            // real (#77).
                            Expanded(
                              child: Text(
                                paired
                                    ? 'Tablet paired'
                                    : 'Waiting for pairing…',
                                style: HandsText.webLabel,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          paired
                              ? 'Their tablet is set up.'
                              : 'Reload this page to see when the tablet is '
                                    'paired.',
                          style: HandsText.webHint.copyWith(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  WebCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        Text('STARTING PLAN', style: HandsText.webEyebrow),
                        if (plan == null)
                          Text('No Plan yet', style: HandsText.webLabel)
                        else ...[
                          for (final i in plan.items)
                            Text(
                              '${i.exercise} · Level ${i.difficultyLevel} · '
                              '${i.trials} balloons',
                              style: HandsText.webLabel,
                            ),
                          Text(
                            '×$runs run${runs == 1 ? '' : 's'} · '
                            '${plan.weekdays.length == 7 ? 'every day' : '${plan.weekdays.length} days a week'}',
                            style: HandsText.webHint.copyWith(fontSize: 14),
                          ),
                        ],
                        OutlinedButton(
                          onPressed: () => context.go('/patients/$id/plan'),
                          child: Text(
                            plan == null
                                ? 'Set their Plan now'
                                : 'Edit their Plan',
                            style: HandsText.webLabel,
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () => context.go('/patients/$id/runs'),
                          child: Text(
                            'Go to Patient',
                            style: HandsText.webLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => context.go('/patients/new'),
                    icon: lineIcon(plusIcon, HandsColors.tealDeep, 18),
                    label: Text(
                      'Add another Patient',
                      style: HandsText.webLabel.copyWith(
                        color: HandsColors.tealDeep,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The tablet's setup screen with the Patient ID filled in, as W3 shows it.
class _TabletIllustration extends StatelessWidget {
  const _TabletIllustration(this.patientId);

  final String patientId;

  @override
  Widget build(BuildContext context) {
    Widget label(String t) => Text(
      t,
      style: HandsText.webEyebrow.copyWith(
        fontSize: 8,
        letterSpacing: 0.5,
        color: HandsColors.ink,
      ),
    );
    return Container(
      width: 300,
      height: 190,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: HandsColors.ink,
        borderRadius: BorderRadius.circular(18),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Row(
          children: [
            Container(
              width: 96,
              padding: const EdgeInsets.all(10),
              alignment: Alignment.centerLeft,
              decoration: const BoxDecoration(
                gradient: HandsGradients.brandVertical,
              ),
              child: Text(
                'Set up this\ntablet',
                style: HandsText.webEyebrow.copyWith(
                  fontSize: 10,
                  letterSpacing: 0,
                  color: HandsColors.white,
                ),
              ),
            ),
            Expanded(
              child: Container(
                color: HandsColors.white,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    label('PATIENT ID'),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        border: Border.all(color: HandsColors.tealDeep),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        patientId,
                        style: HandsText.webLabel.copyWith(fontSize: 11),
                      ),
                    ),
                    const SizedBox(height: 4),
                    label('SETUP PIN'),
                    Row(
                      spacing: 4,
                      children: [
                        for (var i = 0; i < 6; i++)
                          Container(
                            width: 14,
                            height: 16,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: HandsColors.borderControl,
                              ),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      height: 16,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: HandsGradients.brandButton,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        'Continue',
                        style: HandsText.webLabel.copyWith(
                          fontSize: 8,
                          color: HandsColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
