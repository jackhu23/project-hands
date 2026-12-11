import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../cloud/cloud_backend.dart';
import '../models.dart';
import '../profile/photo_source.dart';
import '../theme.dart';
import '../widgets/line_icon.dart';
import 'note_tab.dart';
import 'ot_shell.dart';
import 'patient_facts.dart';
import 'plan_tab.dart';
import 'profile_tab.dart';
import 'runs_tab.dart';
import 'web_parts.dart';

/// The Patient page's tabs, by their path segment; Runs is the default.
const patientTabs = {
  'runs': ('Runs', calendarIcon),
  'plan': ('Plan', fileIcon),
  'profile': ('Profile', userIcon),
  'note': ('Note & appointment', noteIcon),
};

/// W4: the Patient header and tabs. The tab contents come with their own
/// pages (#71, #72, #74).
class PatientPage extends StatelessWidget {
  const PatientPage({
    super.key,
    required this.patientId,
    required this.tab,
    required this.onViewed,
    required this.backend,
    this.runId,
    required this.unsaved,
    this.photoSource,
  });

  final CloudBackend backend;

  /// The run whose Run summary panel is open on the Runs tab.
  final String? runId;

  /// Whether the open tab has edits that leaving would lose.
  final ValueNotifier<bool> unsaved;

  /// Where Profile gets a new photo; the device gallery if null.
  final PhotoSource? photoSource;

  final String patientId;

  /// Called with [patientId] once it's known to be one of the OT's Patients.
  final ValueChanged<String> onViewed;

  /// A key of [patientTabs].
  final String tab;

  @override
  Widget build(BuildContext context) {
    final row = OtShell.of(context).patients
        .where((p) => p.profile.patientId == patientId)
        .firstOrNull;
    if (row == null) {
      // Not this OT's Patient, or gone: open the one they'd land on.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/');
      });
      return const SizedBox.shrink();
    }
    onViewed(patientId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        _Header(row: row, tab: tab),
        switch (tab) {
          'profile' => ProfileTab(
            key: ValueKey(patientId),
            backend: backend,
            row: row,
            photoSource: photoSource ?? DevicePhotoSource(),
          ),
          'note' => NoteTab(
            key: ValueKey(patientId),
            backend: backend,
            row: row,
          ),
          'plan' => PlanTab(
            // A new Patient is a new editor.
            key: ValueKey(patientId),
            backend: backend,
            patient: row.profile,
            unsaved: unsaved,
          ),
          // Keyed so another Patient loads their own runs.
          'runs' => RunsTab(
            key: ValueKey(patientId),
            backend: backend,
            patientId: patientId,
            firstName: row.profile.fullName.split(' ').first,
            runId: runId,
          ),
          _ => const SizedBox.shrink(),
        },
      ],
    );
  }
}

int _age(DateTime born, DateTime now) {
  final hadBirthday =
      now.month > born.month ||
      (now.month == born.month && now.day >= born.day);
  return now.year - born.year - (hadBirthday ? 0 : 1);
}

class _Header extends StatelessWidget {
  const _Header({required this.row, required this.tab});

  final PatientListRow row;
  final String tab;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final p = row.profile;
    final facts = patientFacts(row, now);
    final planItems = row.planHistory.lastOrNull?.plan.items.fold(
      0,
      (n, i) => n + i.runs,
    );
    return WebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
            child: Row(
              spacing: 18,
              children: [
                Avatar(
                  name: p.fullName,
                  photo: p.photo,
                  size: HandsSizes.webHeaderAvatar,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(p.fullName, style: HandsText.webName),
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: p.patientId,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: HandsColors.tealLink,
                              ),
                            ),
                            TextSpan(
                              text:
                                  ' · Age ${_age(p.birthday, now)} · '
                                  'Practising since '
                                  '${DateFormat.yMMMd().format(p.startDate)}',
                            ),
                          ],
                        ),
                        style: HandsText.webInfo,
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _chip(
                            facts.streak > 0
                                ? '${facts.streak}-day streak'
                                : 'No streak yet',
                            flameIcon,
                            HandsColors.pinkPill,
                            HandsColors.redDeep,
                          ),
                          facts.inactive
                              ? _chip(
                                  facts.active,
                                  alertIcon,
                                  HandsColors.pinkPill,
                                  HandsColors.redDeep,
                                )
                              : _chip(
                                  facts.active,
                                  clockIcon,
                                  HandsColors.panel,
                                  HandsColors.inkMuted,
                                ),
                          row.paired
                              ? _chip(
                                  'Tablet paired',
                                  tabletIcon,
                                  HandsColors.tealTint,
                                  HandsColors.tealLink,
                                )
                              : _chip(
                                  'Not paired',
                                  tabletIcon,
                                  HandsColors.panel,
                                  HandsColors.inkMuted,
                                ),
                        ],
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.go('/patients/${p.patientId}/plan'),
                  icon: lineIcon(fileIcon, HandsColors.tealDeep, 18),
                  label: Text(
                    'Edit Plan',
                    style: HandsText.webLabel.copyWith(
                      color: HandsColors.tealDeep,
                      fontSize: 16,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    side: const BorderSide(color: HandsColors.borderStrong),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        HandsSizes.radiusCard,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: HandsColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              children: [
                for (final MapEntry(key: path, value: (label, icon))
                    in patientTabs.entries)
                  _Tab(
                    label: label,
                    icon: icon,
                    url: '/patients/${p.patientId}/$path',
                    current: path == tab,
                    count: switch (path) {
                      'runs' => row.runs.length,
                      'plan' => planItems,
                      _ => null,
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, String icon, Color fill, Color ink) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(HandsSizes.radiusPill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        lineIcon(icon, ink, 14),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: HandsText.webChip.copyWith(color: ink),
          ),
        ),
      ],
    ),
  );
}

/// A tab is a link to its own route.
class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.icon,
    required this.url,
    required this.current,
    required this.count,
  });

  final String label;
  final String icon;
  final String url;
  final bool current;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final ink = current ? HandsColors.tealDeep : HandsColors.inkMuted;
    final count = this.count;
    return Semantics(
      link: true,
      linkUrl: Uri.parse(url),
      selected: current,
      child: InkWell(
        onTap: () => context.go(url),
        child: Container(
          height: HandsSizes.webTabH,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: current ? HandsColors.red : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              lineIcon(icon, ink, 18),
              Text(label, style: HandsText.webTab.copyWith(color: ink)),
              if (count != null && count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: HandsColors.panel,
                    borderRadius: BorderRadius.circular(HandsSizes.radiusPill),
                  ),
                  child: Text(
                    '$count',
                    style: HandsText.webChip.copyWith(fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `/`: opens the last-viewed Patient, else the first, else welcomes an OT
/// with no Patients (W2).
class Landing extends StatelessWidget {
  const Landing({
    super.key,
    required this.lastViewed,
    required this.onAddPatient,
  });

  final String? lastViewed;
  final VoidCallback onAddPatient;

  @override
  Widget build(BuildContext context) {
    final (:ot, :patients) = OtShell.of(context);
    final ids = [for (final p in patients) p.profile.patientId];
    // The last-viewed Patient may belong to another OT, or be gone.
    final id = ids.contains(lastViewed) ? lastViewed : ids.firstOrNull;
    if (id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/patients/$id/runs');
      });
      return const SizedBox.shrink();
    }
    return StateCard(
      icon: usersIcon,
      iconColor: HandsColors.red,
      title: 'Welcome, ${ot.fullName.trim().split(' ').first}',
      message:
          "You don't have any Patients yet. Add your first Patient to set "
          'their Plan and pair their tablet.',
      action: GradientButton(
        label: 'Add Patient',
        icon: plusIcon,
        onPressed: onAddPatient,
      ),
    );
  }
}
