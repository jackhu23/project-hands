import 'package:flutter/material.dart';

import '../cloud/cloud_backend.dart';
import '../database.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/number_pad.dart';
import '../widgets/pin_boxes.dart';
import 'pairing_screen.dart';
import 'pending_runs.dart';

/// Asks the OT for the setup PIN, then uploads unsent runs, un-pairs, wipes
/// the Patient's local data and returns to Pairing. Nothing is wiped unless
/// every run is safely uploaded.
Future<void> showUnpairDialog(
  BuildContext context, {
  required HandsDatabase database,
  required CloudBackend backend,
  required PatientProfile patient,
}) async {
  final navigator = Navigator.of(context);
  final done = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x8C0B2D3C),
    builder: (_) =>
        _UnpairDialog(database: database, backend: backend, patient: patient),
  );
  if (done == true) {
    await navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => PairingScreen(database: database, backend: backend),
      ),
      (_) => false,
    );
  }
}

class _UnpairDialog extends StatefulWidget {
  const _UnpairDialog({
    required this.database,
    required this.backend,
    required this.patient,
  });

  final HandsDatabase database;
  final CloudBackend backend;
  final PatientProfile patient;

  @override
  State<_UnpairDialog> createState() => _UnpairDialogState();
}

class _UnpairDialogState extends State<_UnpairDialog> {
  late final _pending = PendingRuns(widget.database, widget.backend);
  var _pin = '';
  var _busy = false;
  var _pinWrong = false;
  String? _error;
  int _pendingRuns = 0;

  @override
  void initState() {
    super.initState();
    _pending.list().then((runs) {
      if (mounted) setState(() => _pendingRuns = runs.length);
    });
  }

  void _key(String Function(String pin) change) {
    if (_busy) return;
    setState(() {
      // After an error the next key press starts the PIN again.
      final pin = _error == null ? _pin : '';
      _pin = change(pin);
      _error = null;
      _pinWrong = false;
    });
  }

  Future<void> _unpair() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      try {
        await _pending.upload();
      } on CloudException catch (e) {
        if (e.failure == CloudFailure.offline) rethrow;
        final left = (await _pending.list()).length;
        throw _Message("Couldn't send ${runsCount(left)}. Try again.");
      }
      await widget.backend.unpair(_pin);
      // Everything was uploaded above, so nothing pending is lost.
      await widget.database.clearAll();
      if (mounted) Navigator.of(context).pop(true);
    } on CloudException catch (e) {
      _fail(switch (e.failure) {
        CloudFailure.offline =>
          'Connect to the internet to un-pair, so no runs are lost.',
        CloudFailure.wrongCredentials =>
          "That Setup PIN doesn't match. Check it on the Patient's Profile "
              'tab in the OT web app, then try again.',
        _ => "Couldn't un-pair this tablet. Try again.",
      }, pinWrong: e.failure == CloudFailure.wrongCredentials);
    } on _Message catch (m) {
      _fail(m.text);
    }
  }

  void _fail(String message, {bool pinWrong = false}) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
      _pinWrong = pinWrong;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;
    final pronounFree =
        'This tablet will forget ${p.fullName} (${p.patientId}) '
        'and go back to the setup screen. Their runs stay saved at the clinic.';
    return Dialog(
      backgroundColor: HandsColors.white,
      insetPadding: const EdgeInsets.all(HandsSizes.gap),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HandsSizes.radiusStage),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(40),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            spacing: 40,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('FOR YOUR OT', style: HandsText.eyebrow),
                    const SizedBox(height: HandsSizes.gapXS),
                    Semantics(
                      header: true,
                      child: Text(
                        'Un-pair this tablet?',
                        style: HandsText.sectionTitle.copyWith(fontSize: 32),
                      ),
                    ),
                    const SizedBox(height: HandsSizes.gapS),
                    Text(pronounFree, style: HandsText.body),
                    if (_pendingRuns > 0) ...[
                      const SizedBox(height: HandsSizes.gapS),
                      _note(
                        "${runsCount(_pendingRuns)} ${_pendingRuns == 1 ? "hasn't" : "haven't"} "
                        'been sent yet. They upload first.',
                        HandsColors.panel,
                        HandsColors.ink,
                      ),
                    ],
                    const SizedBox(height: HandsSizes.gapS),
                    Text('Setup PIN', style: HandsText.demoCaption),
                    const SizedBox(height: HandsSizes.gapXS),
                    PinBoxes(
                      digits: _pin.length,
                      error: _pinWrong,
                      boxSize: const Size(52, 66),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: HandsSizes.gapS),
                      _note(_error!, HandsColors.pinkPill, HandsColors.redDeep),
                    ],
                    const SizedBox(height: HandsSizes.gapS),
                    Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => Navigator.of(context).pop(false),
                            style: OutlinedButton.styleFrom(
                              fixedSize: const Size.fromHeight(64),
                              side: const BorderSide(
                                color: HandsColors.borderStrong,
                                width: HandsSizes.controlBorderW,
                              ),
                            ),
                            child: Text('Cancel', style: HandsText.buttonSmall),
                          ),
                        ),
                        Expanded(
                          child: FilledButton(
                            onPressed: _pin.length == 6 && !_busy
                                ? _unpair
                                : null,
                            style: FilledButton.styleFrom(
                              fixedSize: const Size.fromHeight(64),
                              backgroundColor: HandsColors.redDeep,
                              disabledBackgroundColor: HandsColors.redDeep
                                  .withValues(alpha: 0.5),
                            ),
                            child: Text(
                              _busy ? 'Un-pairing…' : 'Un-pair',
                              style: HandsText.chip.copyWith(
                                color: HandsColors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              NumberPad(
                keySize: const Size(88, 68),
                gap: 10,
                onDigit: (d) => _key((pin) => pin.length < 6 ? pin + d : pin),
                onClear: () => _key((_) => ''),
                onBackspace: () => _key(
                  (pin) => pin.isEmpty ? pin : pin.substring(0, pin.length - 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _note(String text, Color fill, Color color) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(HandsSizes.gapS),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
    ),
    child: Semantics(
      liveRegion: true,
      child: Text(
        text,
        style: HandsText.rowTitle.copyWith(fontSize: 17, color: color),
      ),
    ),
  );
}

class _Message implements Exception {
  const _Message(this.text);

  final String text;
}
