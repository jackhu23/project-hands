import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../cloud/cloud_backend.dart';
import '../models.dart';
import '../profile/photo_source.dart';
import '../theme.dart';
import '../widgets/line_icon.dart';
import 'ot_shell.dart';
import 'web_parts.dart';

const _uploadIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4M17 8l-5-5-5 5M12 3v12"/></svg>';
const _eyeIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>';

final _dateFormat = DateFormat('MM/dd/yyyy');

/// W4 Profile: edit the Patient's details and manage their setup PIN.
class ProfileTab extends StatelessWidget {
  const ProfileTab({
    super.key,
    required this.backend,
    required this.row,
    required this.photoSource,
  });

  final CloudBackend backend;
  final PatientListRow row;
  final PhotoSource photoSource;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 20,
    children: [
      Expanded(
        child: _ProfileForm(
          backend: backend,
          row: row,
          photoSource: photoSource,
        ),
      ),
      SizedBox(
        width: 340,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            _SetupPin(backend: backend, patientId: row.profile.patientId),
            _TabletCard(paired: row.paired),
          ],
        ),
      ),
    ],
  );
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({
    required this.backend,
    required this.row,
    required this.photoSource,
  });

  final CloudBackend backend;
  final PatientListRow row;
  final PhotoSource photoSource;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  late final _name = TextEditingController(text: widget.row.profile.fullName);
  late DateTime _birthday = widget.row.profile.birthday;
  late DateTime _start = widget.row.profile.startDate;
  late Uint8List? _photo = widget.row.profile.photo;
  bool _photoChanged = false;
  String? _message;
  bool _error = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _say(String message, {bool error = false}) => setState(() {
    _message = message;
    _error = error;
  });

  Future<void> _changePhoto() async {
    try {
      final photo = await widget.photoSource.chooseFromGallery();
      if (photo != null && mounted) {
        setState(() {
          _photo = photo;
          _photoChanged = true;
        });
      }
    } on Object {
      if (mounted) _say("Couldn't use that photo.", error: true);
    }
  }

  Future<DateTime?> _pick(DateTime current) => showDatePicker(
    context: context,
    initialDate: current,
    firstDate: DateTime(1900),
    lastDate: DateTime(2100),
  );

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return _say('Enter their name.', error: true);
    setState(() {
      _busy = true;
      _message = null;
    });
    final id = widget.row.profile.patientId;
    final reload = OtShell.reloader(context);
    try {
      await widget.backend.updatePatient(
        id,
        fullName: name,
        birthday: _birthday,
        startDate: _start,
      );
      final photo = _photo;
      if (_photoChanged && photo != null) {
        await widget.backend.setPatientPhoto(id, photo, DateTime.now());
        _photoChanged = false;
      }
      await reload();
      if (mounted) _say('Saved.');
    } on CloudException {
      if (mounted) {
        _say(
          "Couldn't save. Check your connection and try again.",
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.row.profile.fullName.trim().split(' ').first;
    return WebCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Profile',
              style: HandsText.webTitle.copyWith(fontSize: 24),
            ),
          ),
          Row(
            spacing: 18,
            children: [
              ListenableBuilder(
                listenable: _name,
                builder: (_, _) =>
                    Avatar(name: _name.text, photo: _photo, size: 104),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _changePhoto,
                      icon: lineIcon(_uploadIcon, HandsColors.ink, 18),
                      label: Text(
                        'Upload new photo',
                        style: HandsText.webLabel,
                      ),
                    ),
                    Text(
                      '$first can also change their photo on the tablet. '
                      'The latest change wins.',
                      style: HandsText.webHint.copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
          WebField(
            'Full name',
            TextField(
              controller: _name,
              style: HandsText.webInput,
              decoration: webInputDecoration(),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Expanded(
                child: PickerField(
                  'Birthday',
                  text: _dateFormat.format(_birthday),
                  icon: calendarIcon,
                  onTap: () async {
                    final d = await _pick(_birthday);
                    if (d != null) setState(() => _birthday = d);
                  },
                ),
              ),
              Expanded(
                child: PickerField(
                  'Start date',
                  text: _dateFormat.format(_start),
                  icon: calendarIcon,
                  onTap: () async {
                    final d = await _pick(_start);
                    if (d != null) setState(() => _start = d);
                  },
                ),
              ),
            ],
          ),
          const Divider(height: 1, color: HandsColors.border),
          Row(
            spacing: 16,
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _message ?? '',
                    style: _error ? HandsText.webError : HandsText.webHint,
                  ),
                ),
              ),
              Opacity(
                opacity: _busy ? 0.6 : 1,
                child: GradientButton(
                  label: 'Save changes',
                  onPressed: _busy ? null : _save,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SetupPin extends StatefulWidget {
  const _SetupPin({required this.backend, required this.patientId});

  final CloudBackend backend;
  final String patientId;

  @override
  State<_SetupPin> createState() => _SetupPinState();
}

class _SetupPinState extends State<_SetupPin> {
  /// How long Show keeps the PIN on screen.
  static const shownFor = Duration(seconds: 30);

  String? _pin;
  bool _fetching = false;
  String? _error;
  Timer? _hide;

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  Future<void> _show() async {
    setState(() => _fetching = true);
    try {
      final pin = await widget.backend.setupPin(widget.patientId);
      if (!mounted) return;
      setState(() {
        _pin = pin;
        _error = null;
      });
      _hide = Timer(shownFor, () {
        if (mounted) setState(() => _pin = null);
      });
    } on CloudException {
      if (mounted) setState(() => _error = "Couldn't get the PIN.");
    } finally {
      if (mounted) setState(() => _fetching = false);
    }
  }

  Future<void> _reset() async {
    final reload = OtShell.reloader(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset setup PIN?'),
        content: const Text('This un-pairs their current tablet.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset PIN'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final pin = await widget.backend.resetSetupPin(widget.patientId);
      if (!mounted) return await reload();
      _hide?.cancel();
      setState(() {
        _pin = null;
        _error = null;
      });
      // The new PIN shows once, here, and is gone when this is closed.
      unawaited(
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('New setup PIN'),
            content: Text(
              '${widget.patientId}\n$pin',
              style: HandsText.webName,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      );
      // The tablet is un-paired now.
      await reload();
    } on CloudException {
      if (mounted) setState(() => _error = "Couldn't reset the PIN.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final pin = _pin;
    return WebCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text('SETUP PIN', style: HandsText.webEyebrow),
          Row(
            children: [
              Expanded(
                child: Text(
                  pin ?? '••• •••',
                  style: HandsText.webName.copyWith(letterSpacing: 4),
                ),
              ),
              OutlinedButton.icon(
                onPressed: pin == null && !_fetching ? _show : null,
                icon: lineIcon(_eyeIcon, HandsColors.tealDeep, 18),
                label: Text(
                  'Show',
                  style: HandsText.webLabel.copyWith(
                    color: HandsColors.tealDeep,
                  ),
                ),
              ),
            ],
          ),
          Text(
            'Use with Patient ID ${widget.patientId} to pair a tablet.',
            style: HandsText.webHint.copyWith(fontSize: 14),
          ),
          const Divider(height: 1, color: HandsColors.border),
          OutlinedButton.icon(
            onPressed: _reset,
            icon: lineIcon(refreshIcon, HandsColors.red, 18),
            label: Text(
              'Reset PIN',
              style: HandsText.webLabel.copyWith(color: HandsColors.red),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              side: const BorderSide(color: HandsColors.red),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              lineIcon(alertIcon, HandsColors.redDeep, 16),
              Expanded(
                child: Text(
                  _error ??
                      "Resetting un-pairs their current tablet. You'll need "
                          'to pair it again.',
                  style: HandsText.webError.copyWith(fontSize: 14),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TabletCard extends StatelessWidget {
  const _TabletCard({required this.paired});

  final bool paired;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: HandsColors.panel,
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text('TABLET', style: HandsText.webEyebrow),
        Row(
          spacing: 8,
          children: [
            lineIcon(tabletIcon, HandsColors.tealDeep, 20),
            Text(
              paired ? 'Paired' : 'Not paired',
              style: HandsText.webLabel.copyWith(
                fontSize: 18,
                color: HandsColors.tealDeep,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
