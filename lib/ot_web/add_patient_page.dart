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
import '../widgets/line_icon.dart';
import 'ot_shell.dart';
import 'plan_editor.dart';
import 'web_parts.dart';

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
      _nameError = name.length < 2 || name.length > 80
          ? 'Enter their full name.'
          : null;
      _birthdayError = birthday == null ? 'Enter their birthday.' : null;
      _planError = _planOn && !planIsValid(_plan)
          ? (_plan.weekdays.isEmpty
                ? 'Pick at least one Plan day.'
                : 'Check every Plan item.')
          : null;
      _saveError = null;
    });
    if (_nameError != null || birthday == null || _planError != null) return;
    final reload = OtShell.reloader(context);
    final router = GoRouter.of(context);
    setState(() => _busy = true);
    try {
      final created = await widget.backend.createPatient(
        fullName: name,
        birthday: birthday,
        startDate: _start,
        photo: _photo,
      );
      final id = created.profile.patientId;
      if (_planOn) {
        try {
          await widget.backend.setPlan(id, _plan);
        } on CloudException {
          // The Patient exists now, so go on; Patient added offers the Plan.
        }
      }
      widget.onAdded(id);
      await reload();
      widget.unsaved.value = false;
      router.go('/patients/$id/added');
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

  Widget _error(String? text) => text == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Semantics(
            liveRegion: true,
            child: Text(text, style: HandsText.webError),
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
                          TextField(
                            controller: _name,
                            style: HandsText.webInput,
                            decoration: webInputDecoration().copyWith(
                              hintText: 'First and last name',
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
                                text: _birthday == null
                                    ? 'mm/dd/yyyy'
                                    : _dateFormat.format(_birthday!),
                                icon: calendarIcon,
                                onTap: () async {
                                  final d = await _pick(
                                    _birthday ?? DateTime(1950),
                                    DateTime(1900),
                                    today,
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
              Container(
                width: 300,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: HandsColors.zebra,
                  borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
                  border: Border.all(color: HandsColors.borderControl),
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
                _error(_planError),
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
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text.rich(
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
              ),
              if (_saveError != null)
                Semantics(
                  liveRegion: true,
                  child: Text(_saveError!, style: HandsText.webError),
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
class PatientAddedPage extends StatefulWidget {
  const PatientAddedPage({
    super.key,
    required this.backend,
    required this.patientId,
  });

  final CloudBackend backend;
  final String patientId;

  @override
  State<PatientAddedPage> createState() => _PatientAddedPageState();
}

class _PatientAddedPageState extends State<PatientAddedPage> {
  String? _pin;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final pin = await widget.backend.setupPin(widget.patientId);
      if (mounted) setState(() => _pin = pin);
    } on CloudException {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final row = OtShell.of(context).patients
        .where((p) => p.profile.patientId == widget.patientId)
        .firstOrNull;
    if (row == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/');
      });
      return const SizedBox.shrink();
    }
    final p = row.profile;
    final plan = row.planHistory.lastOrNull?.plan;
    final pin = _pin;
    final id = widget.patientId;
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
                    ? (_failed ? "Couldn't load" : '••• •••')
                    : '${pin.substring(0, 3)} ${pin.substring(3)}',
              ),
            ],
          ),
        ),
        if (_failed)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: _load,
              child: Text('Try again', style: HandsText.webLabel),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 20,
          children: [
            Expanded(
              child: WebCard(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 16,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Pair their tablet',
                        style: HandsText.webStateTitle.copyWith(fontSize: 24),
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: HandsText.webLabel),
                                Text(sub, style: HandsText.webHint),
                              ],
                            ),
                          ),
                        ],
                      ),
                    // shortcut: no Print setup card yet; add the print
                    // stylesheet when the clinic wants paper cards.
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
                        // shortcut: read once, not polled every 5 s; poll
                        // once the cloud backend is real (#77).
                        Text(
                          row.paired ? 'Tablet paired' : 'Waiting for pairing…',
                          style: HandsText.webLabel,
                        ),
                        Text(
                          row.paired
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
                            plan.weekdays.length == 7
                                ? 'every day'
                                : '${plan.weekdays.length} days a week',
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
