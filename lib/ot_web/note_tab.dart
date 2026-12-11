import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../cloud/cloud_backend.dart';
import '../models.dart';
import '../theme.dart';
import '../therapist/my_therapist_screen.dart';
import '../therapist/ot_note_card.dart';
import 'web_parts.dart';

/// The longest OT note the tablet shows.
const noteMaxLength = 280;

/// W4 Note & appointment: the OT note and the next appointment, each with a
/// preview of how it looks on the Patient's tablet.
class NoteTab extends StatefulWidget {
  const NoteTab({super.key, required this.backend, required this.row});

  final CloudBackend backend;
  final PatientListRow row;

  @override
  State<NoteTab> createState() => _NoteTabState();
}

class _NoteTabState extends State<NoteTab> {
  final _note = TextEditingController();
  OtNote? _saved;
  DateTime? _date;
  TimeOfDay? _time;
  bool _loaded = false;
  bool _failed = false;
  String? _noteMessage;
  String? _apptMessage;
  bool _busy = false;

  /// The OT changed the appointment, so a past one is worth a warning.
  bool _edited = false;

  String get _id => widget.row.profile.patientId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final state = await widget.backend.patientState(_id);
      if (!mounted) return;
      setState(() {
        _saved = state.otNote;
        _note.text = state.otNote?.text ?? '';
        _setAppointment(state.nextAppointment);
        _loaded = true;
      });
    } on CloudException {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _setAppointment(DateTime? at) {
    final local = at?.toLocal();
    _date = local == null ? null : DateTime(local.year, local.month, local.day);
    _time = local == null ? null : TimeOfDay.fromDateTime(local);
  }

  DateTime? get _startsAt => _date == null || _time == null
      ? null
      : DateTime(
          _date!.year,
          _date!.month,
          _date!.day,
          _time!.hour,
          _time!.minute,
        );

  bool get _past => _startsAt?.isBefore(DateTime.now()) ?? false;

  bool get _canSaveAppointment => _startsAt != null && !_past && !_busy;

  /// Runs [save], and says [done] or that it couldn't.
  Future<void> _run(
    Future<void> Function() save,
    String done,
    void Function(String) say,
  ) async {
    setState(() => _busy = true);
    try {
      await save();
      if (mounted) setState(() => say(done));
    } on CloudException {
      if (mounted) {
        setState(
          () => say("Couldn't save. Check your connection and try again."),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveNote() async {
    final text = _note.text.trim();
    await _run(
      () async {
        await widget.backend.setOtNote(_id, text);
        _saved = (text: text, updatedAt: DateTime.now());
      },
      'Saved.',
      (m) => _noteMessage = m,
    );
  }

  Future<void> _saveAppointment() => _run(
    () => widget.backend.setNextAppointment(_id, _startsAt),
    'Saved.',
    (m) => _apptMessage = m,
  );

  Future<void> _clearAppointment() => _run(
    () async {
      await widget.backend.setNextAppointment(_id, null);
      _date = null;
      _time = null;
    },
    'No appointment.',
    (m) => _apptMessage = m,
  );

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day);
    final saved = _date ?? now;
    final d = await showDatePicker(
      context: context,
      // A saved appointment may have passed.
      initialDate: saved.isBefore(first) ? first : saved,
      firstDate: first,
      lastDate: DateTime(now.year + 2),
    );
    if (d != null) {
      setState(() {
        _date = d;
        _edited = true;
      });
    }
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (t != null) {
      setState(() {
        _time = t;
        _edited = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return StateCard(
        icon: cloudOffIcon,
        iconColor: HandsColors.tealDeep,
        title: "Couldn't load this",
        message:
            "We couldn't reach the server. Check your connection and try "
            'again. Nothing has been lost.',
        action: GradientButton(
          label: 'Try again',
          icon: refreshIcon,
          onPressed: _load,
        ),
      );
    }
    if (!_loaded) return const SizedBox.shrink();
    final first = widget.row.profile.fullName.trim().split(' ').first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        _withPreview(_noteCard(first), _notePreview()),
        _withPreview(_appointmentCard(), _appointmentPreview()),
      ],
    );
  }

  Widget _withPreview(Widget card, Widget preview) {
    final tablet = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text('PREVIEW · ON THE TABLET', style: HandsText.webEyebrow),
        // The tablet's bezel.
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: HandsColors.white,
            border: Border.all(color: HandsColors.tealDeep, width: 8),
            borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
          ),
          child: preview,
        ),
      ],
    );
    // The preview drops below the card when there isn't room beside it.
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < HandsSizes.webSplitBelow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 20,
              children: [card, tablet],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 20,
              children: [
                Expanded(child: card),
                SizedBox(width: 340, child: tablet),
              ],
            ),
    );
  }

  Widget _noteCard(String first) {
    final saved = _saved;
    return WebCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Note to $first',
                    style: HandsText.webTitle.copyWith(fontSize: 24),
                  ),
                ),
              ),
              if (saved != null)
                Text(
                  'Last updated ${DateFormat('MMM d').format(saved.updatedAt.toLocal())}',
                  style: HandsText.webHint.copyWith(fontSize: 14),
                ),
            ],
          ),
          Text(
            'Shown as "From your therapist" on their tablet: My progress, '
            'each Run summary and My therapist.',
            style: HandsText.webHint.copyWith(fontSize: 14),
          ),
          Semantics(
            label: 'Note',
            child: TextField(
              controller: _note,
              maxLines: 4,
              style: HandsText.webInput,
              decoration: webInputDecoration().copyWith(
                contentPadding: const EdgeInsets.all(14),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: _note,
            builder: (_, _) {
              final length = _note.text.trim().length;
              final over = length > noteMaxLength;
              return Row(
                spacing: 16,
                children: [
                  Text(
                    '$length / $noteMaxLength',
                    style: over ? HandsText.webError : HandsText.webHint,
                  ),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        over
                            ? 'Shorten the note to save it.'
                            : _noteMessage ?? '',
                        style: over ? HandsText.webError : HandsText.webHint,
                      ),
                    ),
                  ),
                  Opacity(
                    opacity: over || _busy ? 0.6 : 1,
                    child: GradientButton(
                      label: 'Save note',
                      onPressed: over || _busy ? null : _saveNote,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _notePreview() => ListenableBuilder(
    listenable: _note,
    builder: (_, _) => OtNoteCard((
      text: _note.text.trim(),
      updatedAt: _saved?.updatedAt ?? DateTime.now(),
    )),
  );

  Widget _appointmentCard() => WebCard(
    padding: const EdgeInsets.all(28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Next appointment',
            style: HandsText.webTitle.copyWith(fontSize: 24),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            Expanded(
              child: PickerField(
                'Date',
                text: _date == null
                    ? ''
                    : DateFormat('MM/dd/yyyy').format(_date!),
                icon: calendarIcon,
                onTap: _pickDate,
              ),
            ),
            Expanded(
              child: PickerField(
                'Time',
                text: _time == null ? '' : _time!.format(context),
                icon: clockIcon,
                onTap: _pickTime,
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton(
              onPressed: _busy ? null : _clearAppointment,
              child: Text(
                'Clear appointment',
                style: HandsText.webLabel.copyWith(color: HandsColors.tealDeep),
              ),
            ),
            Semantics(
              liveRegion: true,
              child: _past && _edited
                  ? Text(
                      'Pick a time in the future.',
                      style: HandsText.webError,
                    )
                  : Text(_apptMessage ?? '', style: HandsText.webHint),
            ),
            Opacity(
              opacity: _canSaveAppointment ? 1 : 0.6,
              child: GradientButton(
                label: 'Save appointment',
                onPressed: _canSaveAppointment ? _saveAppointment : null,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _appointmentPreview() => AppointmentCard(_past ? null : _startsAt);
}
