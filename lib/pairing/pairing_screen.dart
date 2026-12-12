import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../cloud/cloud_backend.dart';
import '../database.dart';
import '../home_screen.dart';
import '../main.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/line_icon.dart';
import '../widgets/number_pad.dart';
import '../widgets/pin_boxes.dart';

const wrongCredentialsMessage =
    "That Patient ID and Setup PIN don't match. Check both on the Patient's "
    'Profile tab in the OT web app, then try again.';
const offlineMessage = "Can't reach the clinic. Check the Wi-Fi and try again.";

String runsCount(int n) => n == 1 ? '1 run' : '$n runs';

/// Pairing: the OT ties this tablet to one Patient. It is the only screen an
/// unpaired tablet can reach.
class PairingScreen extends StatefulWidget {
  const PairingScreen({
    super.key,
    required this.database,
    required this.backend,
    this.unpairedByOt = false,
  });

  final HandsDatabase database;
  final CloudBackend backend;

  /// The OT ended this tablet's session, so the unsent runs it still holds
  /// are mentioned.
  final bool unpairedByOt;

  @override
  State<PairingScreen> createState() => _PairingScreenState();
}

enum _Step { enter, connecting, confirm }

enum _Field { id, pin }

class _PairingScreenState extends State<PairingScreen> {
  static const _maxIdDigits =
      3; // Patient IDs are P- and three digits, as P-001

  var _step = _Step.enter;
  var _field = _Field.id;
  var _id = '', _pin = '';
  String? _error;
  var _clearPinOnKey = false;
  var _pairing = false;
  PatientProfile? _profile;
  int _pendingRuns = 0;

  /// Bumped to ignore the answer of a lookup the OT cancelled.
  var _attempt = 0;

  /// The Patient ID as the backend knows it, such as P-001.
  String get _patientId => 'P-${_id.padLeft(3, '0')}';

  @override
  void initState() {
    super.initState();
    if (widget.unpairedByOt) {
      widget.database.unsentRuns().then((n) {
        if (mounted) setState(() => _pendingRuns = n);
      });
    }
  }

  void _key(void Function() change) => setState(() {
    // After a refused PIN the next key press starts it again.
    if (_clearPinOnKey) _pin = '';
    _clearPinOnKey = false;
    _error = null;
    change();
  });

  void _digit(String d) => _key(() {
    if (_field == _Field.id) {
      if (_id.length < _maxIdDigits) _id += d;
    } else if (_pin.length < 6) {
      _pin += d;
    }
  });

  void _clear() => _key(() => _field == _Field.id ? _id = '' : _pin = '');

  void _backspace() => _key(() {
    String drop(String s) => s.isEmpty ? s : s.substring(0, s.length - 1);
    if (_field == _Field.id) {
      _id = drop(_id);
    } else {
      _pin = drop(_pin);
    }
  });

  String _messageFor(CloudFailure failure) => failure == CloudFailure.offline
      ? offlineMessage
      : wrongCredentialsMessage;

  Future<PatientProfileRow?> _heldPatient() =>
      widget.database.select(widget.database.patientProfiles).getSingleOrNull();

  void _backToEnter(CloudFailure failure) => setState(() {
    _error = _messageFor(failure);
    _clearPinOnKey = failure == CloudFailure.wrongCredentials;
    _step = _Step.enter;
  });

  Future<void> _lookUp() async {
    final attempt = ++_attempt;
    setState(() {
      _step = _Step.connecting;
      _error = null;
    });
    try {
      final profile = await widget.backend.lookUpPatient(_patientId, _pin);
      final held = await _heldPatient();
      var unsent = 0;
      if (held != null && held.patientId != profile.patientId) {
        unsent = await widget.database.unsentRuns();
      }
      if (!mounted || attempt != _attempt) return;
      setState(() {
        if (unsent > 0) {
          // The old Patient's runs must reach the clinic before this tablet
          // takes another Patient.
          _error =
              'This tablet still holds ${runsCount(unsent)} for '
              "${held!.patientId} that haven't been sent. Pair it to "
              '${held.patientId} again first.';
          _clearPinOnKey = false;
          _step = _Step.enter;
          return;
        }
        _profile = profile;
        _step = _Step.confirm;
      });
    } on CloudException catch (e) {
      if (!mounted || attempt != _attempt) return;
      _backToEnter(e.failure);
    }
  }

  Future<void> _pair() async {
    if (_pairing) return;
    setState(() => _pairing = true);
    final navigator = Navigator.of(context);
    // The app's, however Pairing was reached (launch or Un-pair).
    final outbox = context.findAncestorWidgetOfExactType<HandsApp>()?.outbox;
    final patientId = _patientId;
    try {
      await widget.backend.pair(patientId, _pin);
      final state = await widget.backend.patientState(patientId);
      // A replacement tablet shows the Patient's full My progress.
      final history = await widget.backend.runs(patientId);
      // Nothing of a previous Patient stays (none is pending: _lookUp checked).
      await widget.database.transaction(() async {
        final held = await _heldPatient();
        if (held != null && held.patientId != patientId) {
          await widget.database.clearAll();
        }
        await widget.database.cachePatientState(state);
        await widget.database.cacheRuns(history);
      });
    } on CloudException catch (e) {
      if (!mounted) return;
      _pairing = false;
      _backToEnter(e.failure);
      return;
    }
    // Paired again, so runs held back by an ended session can go, and the
    // ended session mustn't send the new Home back here.
    outbox?.sessionEnded.value = false;
    outbox?.sendNow();
    await navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => HomeScreen(
          database: widget.database,
          backend: widget.backend,
          patientId: patientId,
          outbox: outbox,
        ),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_step == _Step.connecting) return _connecting();
    return Scaffold(
      body: Row(
        children: [
          SizedBox(
            width: min(440, MediaQuery.sizeOf(context).width * 0.4),
            child: _leftPanel(),
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(HandsSizes.gap),
                  child: _step == _Step.enter ? _enter() : _confirm(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _connecting() => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(gradient: HandsGradients.brand),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: HandsSizes.gap,
          children: [
            const SizedBox.square(
              dimension: 72,
              child: CircularProgressIndicator(
                color: HandsColors.white,
                strokeWidth: 6,
              ),
            ),
            Text('Connecting to the clinic…', style: HandsText.heroTitle),
            Text(
              'Checking Patient ID $_patientId. This takes a few seconds.',
              style: HandsText.bodyOnTeal,
            ),
            const SizedBox(height: HandsSizes.gapS),
            OutlinedButton(
              onPressed: () => setState(() {
                _attempt++;
                _step = _Step.enter;
              }),
              style: OutlinedButton.styleFrom(
                fixedSize: const Size(260, HandsSizes.buttonSecondaryH),
                side: const BorderSide(
                  color: HandsColors.onTealOutline,
                  width: HandsSizes.controlBorderW,
                ),
              ),
              child: Text('Cancel', style: HandsText.chip),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _leftPanel() {
    Widget step(
      String n,
      String label, {
      required bool done,
      required bool current,
    }) => Row(
      spacing: HandsSizes.gapS,
      children: [
        CircleAvatar(
          radius: 19,
          backgroundColor: current || done
              ? HandsColors.white
              : Colors.transparent,
          child: done
              ? const Icon(Icons.check, color: HandsColors.tealMid)
              : Text(n, style: HandsText.rowValue),
        ),
        Expanded(child: Text(label, style: HandsText.chip)),
      ],
    );
    final onStep2 = _step == _Step.confirm;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: HandsGradients.brand),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(44),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(
                'assets/logos/carle-health-white.png',
                height: 40,
                semanticLabel: 'Carle Health',
              ),
              const Spacer(),
              Text('FIRST-TIME SETUP', style: HandsText.eyebrowOnTeal),
              const SizedBox(height: HandsSizes.gapXS),
              Semantics(
                header: true,
                child: Text(
                  'Set up this tablet',
                  style: HandsText.heroTitle.copyWith(fontSize: 48),
                ),
              ),
              const SizedBox(height: HandsSizes.gapS),
              Text(
                'Your OT will set this up for you.',
                style: HandsText.bodyOnTeal,
              ),
              const SizedBox(height: HandsSizes.gap),
              step(
                '1',
                'Enter Patient ID and Setup PIN',
                done: onStep2,
                current: !onStep2,
              ),
              const SizedBox(height: HandsSizes.gapS),
              step(
                '2',
                'Check the name and pair',
                done: false,
                current: onStep2,
              ),
              const Spacer(flex: 2),
              Text(
                'HANDS for Patients',
                style: HandsText.bodyOnTeal.copyWith(fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _enter() {
    final error = _error != null;
    final idReady = _id.isNotEmpty;
    final label = HandsText.demoCaption;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 48,
      children: [
        SizedBox(
          width: 368,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.unpairedByOt) _unpairedNotice(),
              Text('STEP 1 OF 2 · FOR YOUR OT', style: HandsText.eyebrow),
              const SizedBox(height: HandsSizes.gapXS),
              Text(
                "Enter the Patient's details",
                style: HandsText.sectionTitle.copyWith(fontSize: 30),
              ),
              const SizedBox(height: HandsSizes.gapS),
              Text('Patient ID', style: label),
              const SizedBox(height: HandsSizes.gapXS),
              Semantics(
                label: 'Patient ID, P-$_id',
                button: true,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => setState(() => _field = _Field.id),
                  child: Container(
                    height: 72,
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: HandsColors.white,
                      borderRadius: BorderRadius.circular(
                        HandsSizes.radiusCard,
                      ),
                      border: Border.all(
                        width: _field == _Field.id && !error ? 3 : 2,
                        color: error
                            ? HandsColors.redDeep
                            : _field == _Field.id
                            ? HandsColors.tealMid
                            : HandsColors.borderControl,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          'P-',
                          style: HandsText.stepperValue.copyWith(
                            fontSize: 32,
                            color: HandsColors.inkMuted,
                          ),
                        ),
                        Text(
                          _id,
                          style: HandsText.stepperValue.copyWith(fontSize: 32),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: HandsSizes.gapS),
              Text('Setup PIN', style: label),
              const SizedBox(height: HandsSizes.gapXS),
              PinBoxes(
                digits: _pin.length,
                active: _field == _Field.pin,
                error: error,
                onTap: () => setState(() => _field = _Field.pin),
              ),
              const SizedBox(height: HandsSizes.gapXS),
              if (error)
                Container(
                  padding: const EdgeInsets.all(HandsSizes.gapS),
                  decoration: BoxDecoration(
                    color: HandsColors.pinkPill,
                    borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
                  ),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: HandsText.body.copyWith(
                        fontSize: 17,
                        color: HandsColors.redDeep,
                      ),
                    ),
                  ),
                )
              else
                Text(
                  "6 digits. You'll find them on the Patient's Profile tab in the "
                  'OT web app.',
                  style: HandsText.hint,
                ),
              const SizedBox(height: HandsSizes.gapS),
              _gradientButton(
                'Continue',
                idReady && _pin.length == 6 ? _lookUp : null,
                trailing: lineIcon(arrowIcon, HandsColors.white, 26),
              ),
            ],
          ),
        ),
        NumberPad(onDigit: _digit, onClear: _clear, onBackspace: _backspace),
      ],
    );
  }

  Widget _unpairedNotice() => Container(
    margin: const EdgeInsets.only(bottom: HandsSizes.gapS),
    padding: const EdgeInsets.all(HandsSizes.gapS),
    decoration: BoxDecoration(
      color: HandsColors.pinkPill,
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
    ),
    child: Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This tablet was un-paired by your therapist',
            style: HandsText.rowTitle.copyWith(
              fontSize: 18,
              color: HandsColors.redDeep,
            ),
          ),
          if (_pendingRuns > 0)
            Text(
              "${runsCount(_pendingRuns)} ${_pendingRuns == 1 ? "hasn't" : "haven't"} "
              'been sent yet and ${_pendingRuns == 1 ? 'is' : 'are'} kept on this tablet.',
              style: HandsText.hint.copyWith(color: HandsColors.redDarkest),
            ),
        ],
      ),
    ),
  );

  Widget _confirm() {
    final p = _profile!;
    final first = p.fullName.split(' ').first;
    final photo = p.photo;
    return SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('STEP 2 OF 2 · CHECK THE NAME', style: HandsText.eyebrow),
          const SizedBox(height: HandsSizes.gapS),
          Container(
            width: 168,
            height: 168,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: HandsColors.panel,
            ),
            child: photo == null
                ? Center(
                    child: Text(
                      first[0],
                      style: HandsText.heroTitle.copyWith(
                        color: HandsColors.tealMid,
                      ),
                    ),
                  )
                : Image.memory(
                    photo,
                    fit: BoxFit.cover,
                    semanticLabel: p.fullName,
                    // An unreadable photo falls back to the initial.
                    errorBuilder: (_, _, _) => Center(
                      child: Text(
                        first[0],
                        style: HandsText.heroTitle.copyWith(
                          color: HandsColors.tealMid,
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: HandsSizes.gapS),
          Text(
            'Pair this tablet to',
            style: HandsText.sectionTitle.copyWith(color: HandsColors.inkMuted),
          ),
          Text(
            '${p.fullName} (${p.patientId})?',
            textAlign: TextAlign.center,
            style: HandsText.heroTitle.copyWith(
              fontSize: 46,
              color: HandsColors.tealHeading,
            ),
          ),
          const SizedBox(height: HandsSizes.gapXS),
          Text(
            'Born ${DateFormat.yMMMMd().format(p.birthday)} · Practising since '
            '${DateFormat.yMMMd().format(p.startDate)}',
            style: HandsText.caption,
          ),
          const SizedBox(height: HandsSizes.gap),
          _gradientButton(
            'Pair',
            _pairing ? null : _pair,
            height: HandsSizes.buttonPrimaryH,
            trailing: lineIcon(arrowIcon, HandsColors.white, 26),
          ),
          const SizedBox(height: HandsSizes.gapS),
          OutlinedButton(
            onPressed: _pairing
                ? null
                : () => setState(() {
                    _step = _Step.enter;
                    _pin = '';
                    _field = _Field.pin;
                  }),
            style: OutlinedButton.styleFrom(
              fixedSize: const Size.fromHeight(HandsSizes.buttonSecondaryH),
              minimumSize: const Size(double.infinity, 0),
              side: const BorderSide(
                color: HandsColors.borderStrong,
                width: HandsSizes.controlBorderW,
              ),
            ),
            child: Text('Not $first? Go back', style: HandsText.buttonSmall),
          ),
        ],
      ),
    );
  }
}

/// A full-width brand-gradient button, at half strength when disabled.
Widget _gradientButton(
  String label,
  VoidCallback? onPressed, {
  double height = 76,
  Widget? trailing,
}) => Opacity(
  opacity: onPressed == null ? 0.5 : 1,
  child: DecoratedBox(
    decoration: BoxDecoration(
      gradient: HandsGradients.brandButton,
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      boxShadow: const [
        BoxShadow(
          color: HandsColors.shadowStrong,
          blurRadius: HandsSizes.selectedShadowBlur,
          offset: Offset(0, HandsSizes.selectedShadowDy),
        ),
      ],
    ),
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        minimumSize: Size(double.infinity, height),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: HandsSizes.gapXS,
        children: [
          Text(label, style: HandsText.button.copyWith(fontSize: 26)),
          ?trailing,
        ],
      ),
    ),
  ),
);
