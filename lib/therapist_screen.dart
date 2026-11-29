import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'database.dart';
import 'theme.dart';

/// Configures the placement difficulty assigned to each reward level.
class TherapistScreen extends StatefulWidget {
  const TherapistScreen({super.key, required this.database, this.patientId});

  final HandsDatabase database;
  final String? patientId;

  @override
  State<TherapistScreen> createState() => _TherapistScreenState();
}

class _TherapistScreenState extends State<TherapistScreen> {
  List<BalloonLevelRow>? _plan;
  List<int> _difficulties = [];
  List<int> _holdMilliseconds = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;
  int _loadRequest = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(TherapistScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.patientId != widget.patientId ||
        oldWidget.database != widget.database) {
      _load();
    }
  }

  Future<void> _load() async {
    final request = ++_loadRequest;
    final patientId = widget.patientId;
    setState(() {
      _loading = patientId != null;
      _plan = null;
      _error = null;
    });
    if (patientId == null) return;
    try {
      final plan = await widget.database
          .balloonPlan(patientId)
          .timeout(const Duration(seconds: 10));
      if (!mounted || request != _loadRequest) return;
      setState(() {
        _plan = plan;
        _difficulties = plan.map((level) => level.difficultyLevel).toList();
        _holdMilliseconds = plan
            .map((level) => level.holdMilliseconds)
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _loadRequest) return;
      setState(() {
        _loading = false;
        _error = "Couldn't load this patient's levels.";
      });
    }
  }

  Future<void> _save() async {
    final patientId = widget.patientId;
    if (patientId == null || _plan == null || _saving) return;
    final request = _loadRequest;
    final difficulties = List<int>.of(_difficulties);
    final holds = List<int>.of(_holdMilliseconds);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.database.setBalloonLevelSettings(
        patientId,
        difficulties,
        holds,
      );
      if (!mounted || request != _loadRequest) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Level settings saved')));
    } catch (_) {
      if (!mounted || request != _loadRequest) return;
      setState(() => _error = "Couldn't save settings. Please try again.");
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Therapist', style: HandsText.sectionTitle)),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(HandsSizes.pagePadH),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: HandsSizes.gap,
        children: [
          Text('Balloon level settings', style: HandsText.sectionTitle),
          if (widget.patientId case final patientId?)
            Text('Patient $patientId', style: HandsText.body),
          Text(
            'Choose placement difficulty and touch rule for each level. '
            'Saved changes apply to the next run. Earned levels stay unlocked.',
            style: HandsText.body,
          ),
          if (widget.patientId == null)
            Text(
              'Open these settings from the patient Home screen.',
              style: HandsText.body,
            )
          else if (_loading)
            const Center(child: CircularProgressIndicator())
          else ...[
            if (_plan case final plan?)
              for (final (index, level) in plan.indexed)
                _levelSetting(index, level),
            if (_error case final message?)
              Semantics(
                liveRegion: true,
                child: Text(message, style: HandsText.body),
              ),
            if (_plan == null)
              OutlinedButton(onPressed: _load, child: const Text('Try again'))
            else
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(180, HandsSizes.minTouch),
                ),
                child: Text(_saving ? 'Saving…' : 'Save level settings'),
              ),
          ],
          // Compiled out of release builds, so a Patient can't wipe history.
          if (kDebugMode)
            OutlinedButton(
              onPressed: _saving
                  ? null
                  : () async {
                      await widget.database.clearAll();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('All data cleared')),
                      );
                      await _load();
                    },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, HandsSizes.minTouch),
              ),
              child: Text('Clear all data', style: HandsText.link),
            ),
        ],
      ),
    ),
  );

  Widget _levelSetting(int index, BalloonLevelRow level) => Container(
    padding: const EdgeInsets.all(HandsSizes.gap),
    decoration: BoxDecoration(
      color: HandsColors.white,
      border: Border.all(color: HandsColors.border),
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: HandsSizes.gapS,
      children: [
        Text(
          'Level ${level.level} · ${level.unlocked ? 'Unlocked' : 'Locked'}',
          style: HandsText.sectionTitle,
        ),
        Semantics(
          label: 'Level ${level.level} placement difficulty',
          child: DropdownButton<int>(
            value: _difficulties[index],
            isExpanded: true,
            itemHeight: HandsSizes.minTouch,
            onChanged: _saving
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _difficulties[index] = value);
                    }
                  },
            items: const [
              DropdownMenuItem(value: 1, child: Text('Difficulty 1 · Center')),
              DropdownMenuItem(
                value: 2,
                child: Text('Difficulty 2 · Near center'),
              ),
              DropdownMenuItem(
                value: 3,
                child: Text('Difficulty 3 · Wider reach'),
              ),
              DropdownMenuItem(
                value: 4,
                child: Text('Difficulty 4 · Outer reach'),
              ),
            ],
          ),
        ),
        Semantics(
          label: 'Level ${level.level} hold duration',
          child: DropdownButton<int>(
            value: _holdMilliseconds[index],
            isExpanded: true,
            onChanged: _saving
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _holdMilliseconds[index] = value);
                    }
                  },
            items: const [
              DropdownMenuItem(
                value: 0,
                child: Text('Touch and lift · no hold'),
              ),
              DropdownMenuItem(
                value: 500,
                child: Text('Hold 0.5 seconds, then lift'),
              ),
              DropdownMenuItem(
                value: 1000,
                child: Text('Hold 1 second, then lift'),
              ),
              DropdownMenuItem(
                value: 1500,
                child: Text('Hold 1.5 seconds, then lift'),
              ),
              DropdownMenuItem(
                value: 2000,
                child: Text('Hold 2 seconds, then lift'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
