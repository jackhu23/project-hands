import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../cloud/cloud_backend.dart';
import '../models.dart';
import '../profile/photo_source.dart';
import '../theme.dart';
import '../widgets/line_icon.dart';
import 'web_parts.dart';

const _uploadIcon =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4M17 8l-5-5-5 5M12 3v12"/></svg>';

/// W5: the OT edits their own details. Pops the saved [OtDetails], or null
/// on Cancel. The Clinic is shown, never edited. Being a modal route, it
/// traps Tab and Escape closes it.
class MyDetailsDialog extends StatefulWidget {
  const MyDetailsDialog({
    super.key,
    required this.backend,
    required this.ot,
    required this.photoSource,
  });

  final CloudBackend backend;
  final OtDetails ot;
  final PhotoSource photoSource;

  @override
  State<MyDetailsDialog> createState() => _MyDetailsDialogState();
}

class _MyDetailsDialogState extends State<MyDetailsDialog> {
  late final _name = TextEditingController(text: widget.ot.fullName);
  late final _credentials = TextEditingController(text: widget.ot.credentials);
  late final _phone = TextEditingController(text: widget.ot.phone);
  late final _email = TextEditingController(text: widget.ot.email);
  late final _clinic = TextEditingController(text: widget.ot.clinic);
  late Uint8List? _photo = widget.ot.photo;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _credentials.dispose();
    _phone.dispose();
    _email.dispose();
    _clinic.dispose();
    super.dispose();
  }

  OtDetails get _draft => OtDetails(
    fullName: _name.text.trim(),
    credentials: _credentials.text.trim(),
    phone: _phone.text.trim(),
    email: _email.text.trim(),
    photo: _photo,
    clinic: widget.ot.clinic,
  );

  Future<void> _changePhoto() async {
    try {
      final photo = await widget.photoSource.chooseFromGallery();
      if (photo != null && mounted) setState(() => _photo = photo);
    } on Object {
      if (mounted) setState(() => _error = "Couldn't use that photo.");
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter your name.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final details = _draft;
    try {
      await widget.backend.saveOtDetails(details);
      if (mounted) Navigator.of(context).pop(details);
    } on CloudException {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = "Couldn't save. Check your connection and try again.";
        });
      }
    }
  }

  Widget _input(TextEditingController c, {bool enabled = true}) => TextField(
    controller: c,
    enabled: enabled,
    style: HandsText.webInput,
    decoration: webInputDecoration().copyWith(
      fillColor: enabled ? HandsColors.white : HandsColors.panel,
    ),
  );

  @override
  // Can't be dismissed mid-save, or the OT would think they cancelled.
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_header(), _body(), _footer()],
          ),
        ),
      ),
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              'My details',
              style: HandsText.webTitle.copyWith(fontSize: 24),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Close',
          style: IconButton.styleFrom(backgroundColor: HandsColors.panel),
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          icon: lineIcon(closeIcon, HandsColors.ink, 20),
        ),
      ],
    ),
  );

  Widget _body() => Container(
    decoration: const BoxDecoration(
      border: Border.symmetric(
        horizontal: BorderSide(color: HandsColors.border),
      ),
    ),
    padding: const EdgeInsets.all(24),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        Expanded(child: _form()),
        SizedBox(width: 220, child: _preview()),
      ],
    ),
  );

  Widget _form() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      Row(
        spacing: 16,
        children: [
          ListenableBuilder(
            listenable: _name,
            builder: (_, _) =>
                Avatar(name: _name.text, photo: _photo, size: 72),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : _changePhoto,
            icon: lineIcon(_uploadIcon, HandsColors.ink, 18),
            label: Text('Change photo', style: HandsText.webLabel),
          ),
        ],
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Expanded(child: WebField('Full name', _input(_name))),
          Expanded(child: WebField('Credentials', _input(_credentials))),
        ],
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Expanded(child: WebField('Phone', _input(_phone))),
          Expanded(child: WebField('Email', _input(_email))),
        ],
      ),
      WebField('Clinic', _input(_clinic, enabled: false)),
      Text('Set by your administrator.', style: HandsText.webHint),
    ],
  );

  /// The My therapist card, as a Patient sees it, following what is typed.
  Widget _preview() => ListenableBuilder(
    listenable: Listenable.merge([_name, _credentials, _phone, _email]),
    builder: (context, _) {
      final d = _draft;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Text('WHAT PATIENTS SEE', style: HandsText.webEyebrow),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: HandsColors.tealDeep, width: 4),
              borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    gradient: HandsGradients.brandButton,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('MY THERAPIST', style: HandsText.webSidebarEyebrow),
                      Text(d.fullName, style: HandsText.webButton),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Avatar(name: d.fullName, photo: d.photo, size: 44),
                      Text(
                        [
                          if (d.credentials.isNotEmpty) d.credentials,
                          'Occupational therapist',
                        ].join(' · '),
                        style: HandsText.webInfo.copyWith(fontSize: 13),
                      ),
                      Text(d.phone, style: HandsText.webLabel),
                      Text(
                        d.email,
                        style: HandsText.webLabel.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _footer() => Container(
    color: HandsColors.webCanvas,
    padding: const EdgeInsets.all(24),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(_error ?? '', style: HandsText.webError),
          ),
        ),
        OutlinedButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, HandsSizes.webButtonH),
          ),
          child: Text('Cancel', style: HandsText.webLabel),
        ),
        // Focusable like any button; a second tap while saving does nothing.
        Opacity(
          opacity: _busy ? 0.6 : 1,
          child: GradientButton(
            label: 'Save details',
            onPressed: _busy ? null : _save,
          ),
        ),
      ],
    ),
  );
}
