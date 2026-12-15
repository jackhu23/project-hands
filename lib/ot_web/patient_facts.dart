import '../models.dart';
import '../plan_rules.dart';

/// What the OT sees about a Patient at a glance, from their list row.
typedef PatientFacts = ({
  /// "2 of 3 done today", "All done today", "Rest day" or "No plan".
  String today,
  int streak,

  /// "Active 2 hours ago", or "No runs yet".
  String active,

  /// Not active for 3 days or more.
  bool inactive,

  /// Inactive, or no Plan today.
  bool needsAttention,
});

PatientFacts patientFacts(PatientListRow row, DateTime now) {
  final progress = planProgress(row.planHistory, row.runs, now);
  DateTime? last;
  for (final r in row.runs) {
    final t = r.endedAt ?? r.startedAt;
    if (last == null || t.isAfter(last)) last = t;
  }
  final inactive = last != null && now.difference(last).inDays >= 3;
  return (
    today: switch (progress.day) {
      PlanDay.noPlan => 'No plan',
      PlanDay.restDay => 'Rest day',
      PlanDay.planDay when progress.notDone.isEmpty => 'All done today',
      PlanDay.planDay =>
        '${progress.done.length} of ${progress.total} done today',
    },
    streak: streak(row.planHistory, row.runs, now).days,
    active: last == null ? 'No runs yet' : 'Active ${_ago(last, now)}',
    inactive: inactive,
    needsAttention: inactive || progress.day == PlanDay.noPlan,
  );
}

String _ago(DateTime t, DateTime now) {
  final d = now.difference(t);
  String n(int count, String unit) =>
      '$count $unit${count == 1 ? '' : 's'} ago';
  if (d.inDays >= 1) return n(d.inDays, 'day');
  if (d.inHours >= 1) return n(d.inHours, 'hour');
  if (d.inMinutes >= 1) return n(d.inMinutes, 'minute');
  return 'just now';
}
