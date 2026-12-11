import 'package:flutter/material.dart';

import '../cloud/cloud_backend.dart';
import '../models.dart';
import '../plan_rules.dart';
import '../theme.dart';
import 'ot_shell.dart';
import 'plan_editor.dart';
import 'web_parts.dart';

/// W4 Plan: the Plan editor with its tablet preview and a save bar.
/// [unsaved] says whether there are edits to lose, for the app to guard.
class PlanTab extends StatefulWidget {
  const PlanTab({
    super.key,
    required this.backend,
    required this.patient,
    required this.unsaved,
  });

  final CloudBackend backend;
  final PatientProfile patient;
  final ValueNotifier<bool> unsaved;

  @override
  State<PlanTab> createState() => _PlanTabState();
}

class _PlanTabState extends State<PlanTab> {
  Plan? _saved;
  Plan? _draft;
  bool _failed = false;
  bool _saving = false;
  String? _saveError;
  // Changing it gives the editor a new state, which resets it to [_saved].
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    widget.unsaved.value = false;
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final state = await widget.backend.patientState(widget.patient.patientId);
      if (!mounted) return;
      setState(
        () => _saved = _draft =
            state.planHistory.lastOrNull?.plan ??
            Plan(weekdays: {1, 2, 3, 4, 5, 6, 7}, items: const []),
      );
    } on CloudException {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _edited(Plan plan) {
    setState(() {
      _draft = plan;
      _saveError = null;
    });
    widget.unsaved.value = plan != _saved;
  }

  Future<void> _save() async {
    final plan = _draft!;
    final reload = OtShell.reloader(context);
    setState(() => _saving = true);
    try {
      await widget.backend.setPlan(widget.patient.patientId, plan);
      if (!mounted) return;
      setState(() => _saved = plan);
      // The OT may have edited while it saved.
      widget.unsaved.value = _draft != plan;
      await reload();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Plan saved')));
    } on CloudException {
      if (mounted) {
        setState(
          () => _saveError =
              "Couldn't save. Check your connection and try again.",
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _discard() {
    setState(() {
      _draft = _saved;
      _saveError = null;
      _generation++;
    });
    widget.unsaved.value = false;
  }

  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    final draft = _draft;
    if (_failed) {
      return StateCard(
        icon: cloudOffIcon,
        iconColor: HandsColors.tealDeep,
        title: "Couldn't load this",
        message: "We couldn't reach the server. Check your connection.",
        action: GradientButton(
          label: 'Try again',
          icon: refreshIcon,
          onPressed: _load,
        ),
      );
    }
    if (saved == null || draft == null) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final dirty = draft != saved;
    final valid = planIsValid(draft);
    final editor = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        PlanEditor(
          key: ValueKey(_generation),
          initial: saved,
          onChanged: _edited,
        ),
        if (dirty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: HandsColors.pinkPill,
              borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
            ),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    _saveError ??
                        (valid
                            ? 'Unsaved changes'
                            : 'Level 1 to 4, Trials 1 to 30, runs 1 to 5, '
                                  'and at least one Plan day'),
                    style: HandsText.webError,
                  ),
                ),
                OutlinedButton(
                  onPressed: _saving ? null : _discard,
                  child: const Text('Discard'),
                ),
                Opacity(
                  opacity: valid && !_saving ? 1 : 0.5,
                  child: GradientButton(
                    label: 'Save Plan',
                    onPressed: valid && !_saving ? _save : null,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    final preview = PlanPreview(
      plan: draft,
      firstName: widget.patient.fullName.split(' ').first,
    );
    // The preview drops below the editor when there isn't room beside it.
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < HandsSizes.webSplitBelow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 24,
              children: [editor, preview],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 24,
              children: [
                Expanded(child: editor),
                SizedBox(width: 280, child: preview),
              ],
            ),
    );
  }
}
