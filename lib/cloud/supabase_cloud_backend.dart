import 'dart:async';

import 'package:drift/drift.dart' show DataClass, ValueSerializer;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' show ClientException;
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../database.dart';
import '../models.dart';
import 'cloud_backend.dart';

const _patientEmailDomain = '@patients.hands.invalid';

/// The email a Patient's tablet signs in with, as the create-Patient Edge
/// Function makes it; the setup PIN is the password.
String patientEmail(String patientId) =>
    '${patientId.trim().toLowerCase()}$_patientEmailDomain';

/// The Patient ID behind a Patient's sign-in email, or null for anyone else.
String? patientIdOfEmail(String? email) =>
    email != null && email.endsWith(_patientEmailDomain)
    ? email
          .substring(0, email.length - _patientEmailDomain.length)
          .toUpperCase()
    : null;

/// A drift row as its cloud table's columns: the same names in snake_case,
/// and times in UTC with their microseconds.
Map<String, dynamic> toCloudRow(DataClass row) => {
  for (final MapEntry(:key, :value)
      in row.toJson(serializer: const _CloudValues()).entries)
    key.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}'):
        value,
};

/// The drift row a cloud table row maps back to; see [toCloudRow].
T fromCloudRow<T>(
  T Function(Map<String, dynamic> json, {ValueSerializer? serializer}) fromJson,
  Map<String, dynamic> row,
) => fromJson({
  for (final MapEntry(:key, :value) in row.entries)
    key.replaceAllMapped(RegExp('_([a-z])'), (m) => m[1]!.toUpperCase()): value,
}, serializer: const _CloudValues());

class _CloudValues extends ValueSerializer {
  const _CloudValues();

  @override
  dynamic toJson<T>(T value) =>
      value is DateTime ? value.toUtc().toIso8601String() : value;

  @override
  T fromJson<T>(dynamic json) => switch (json) {
    String s when <T>[] is List<DateTime?> => DateTime.parse(s).toLocal() as T,
    num n when <T>[] is List<double?> => n.toDouble() as T,
    _ => json as T,
  };
}

DateTime? _time(Object? iso) =>
    iso == null ? null : DateTime.parse(iso as String).toLocal();

String _date(DateTime day) => DateFormat('yyyy-MM-dd').format(day);

const _photos = 'photos';

typedef _Json = Map<String, dynamic>;

List<_Json> _rows(Object? list) => (list as List).cast<_Json>();

/// The [CloudBackend] on the hosted Supabase project (ADR 0003): tables under
/// Row Level Security, Storage for photos, and the create-Patient and
/// reset-PIN Edge Functions. Thin, so it isn't unit-tested (PRD 0006);
/// tool/supabase_check_test.dart runs it against the hosted project.
class SupabaseCloudBackend implements CloudBackend {
  SupabaseCloudBackend(this._db, {required this._url, required this._key});

  static const _configUrl = String.fromEnvironment('SUPABASE_URL');
  static const _configKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  /// Connects with the URL and publishable key passed with
  /// `--dart-define-from-file=config/supabase.json`. supabase_flutter keeps
  /// the session on the device and holds on to it while offline, so a paired
  /// tablet stays paired across restarts and long offline periods.
  static Future<SupabaseCloudBackend> initialize() async {
    if (_configUrl.isEmpty || _configKey.isEmpty) {
      throw StateError('Run with --dart-define-from-file=config/supabase.json');
    }
    await Supabase.initialize(url: _configUrl, publishableKey: _configKey);
    return SupabaseCloudBackend(
      Supabase.instance.client,
      url: _configUrl,
      key: _configKey,
    );
  }

  final SupabaseClient _db;
  final String _url;
  final String _key;

  GoTrueClient get _auth => _db.auth;

  /// The failure a client error means for the apps, or null for a bug.
  @visibleForTesting
  static CloudFailure? failureOf(Object e) => switch (e) {
    CloudException(:final failure) => failure,
    AuthApiException(code: 'invalid_credentials') =>
      CloudFailure.wrongCredentials,
    AuthRetryableFetchException() ||
    FunctionsFetchException() ||
    ClientException() ||
    TimeoutException() => CloudFailure.offline,
    // Too many tries, such as PIN guesses: try again later.
    AuthException(statusCode: '429') => CloudFailure.offline,
    // The session was revoked (a PIN reset) or signed out elsewhere.
    AuthSessionMissingException() ||
    AuthException(
      code: 'refresh_token_not_found' ||
          'refresh_token_already_used' ||
          'session_not_found' ||
          'session_expired' ||
          'bad_jwt',
    ) ||
    AuthException(statusCode: '401' || '403') => CloudFailure.sessionEnded,
    AuthException() => CloudFailure.denied,
    PostgrestException(code: 'PGRST301' || 'PGRST303') =>
      CloudFailure.sessionEnded,
    // The database unavailable, a statement timeout, or a gateway error
    // (whose HTTP status postgrest puts in code): try later.
    PostgrestException(
      code: 'PGRST000' || 'PGRST001' || 'PGRST002' || 'PGRST003' || '57014',
    ) =>
      CloudFailure.offline,
    PostgrestException(:final code?) when RegExp(r'^5\d\d$').hasMatch(code) =>
      CloudFailure.offline,
    PostgrestException() => CloudFailure.denied,
    FunctionException(status: 401) => CloudFailure.sessionEnded,
    // A server error or rate limit: as with no connection, try later.
    FunctionException(:final status) when status == 429 || status >= 500 =>
      CloudFailure.offline,
    FunctionException() => CloudFailure.denied,
    // With no response, storage_client puts the error's type here.
    StorageException(:final statusCode) => switch (int.tryParse(
      statusCode ?? '',
    )) {
      null || 429 => CloudFailure.offline,
      401 => CloudFailure.sessionEnded,
      final status when status >= 500 => CloudFailure.offline,
      _ => CloudFailure.denied,
    },
    _ => null,
  };

  /// Maps the client's errors to [CloudException]s; anything else is a bug
  /// and goes through as it is.
  static Future<T> _mapErrors<T>(Future<T> Function() body) async {
    try {
      return await body();
    } catch (e) {
      final failure = failureOf(e);
      if (failure == null) rethrow;
      throw CloudException(failure);
    }
  }

  /// A call that needs this tablet paired or the OT signed in.
  Future<T> _call<T>(Future<T> Function() body) async {
    if (_auth.currentSession == null) {
      throw const CloudException(CloudFailure.sessionEnded);
    }
    return _mapErrors(body);
  }

  /// Signs in as the Patient on a throwaway client, so this one's session
  /// stays as it is, and signs it out again after [body].
  Future<T> _asPatient<T>(
    String patientId,
    String setupPin,
    Future<T> Function(SupabaseClient db) body,
  ) => _mapErrors(() async {
    final db = SupabaseClient(
      _url,
      _key,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    try {
      await db.auth.signInWithPassword(
        email: patientEmail(patientId),
        password: setupPin,
      );
      return await body(db);
    } finally {
      // Its session would otherwise count as a paired tablet. shortcut:
      // the OT sees "paired" during a look-up, and for good if this sign-out
      // fails (gotrue clears the local session first, so it can't be
      // retried); record pairing in a table if that matters past the demo.
      if (db.auth.currentSession != null) {
        await db.auth.signOut().catchError((Object _) {});
      }
      await db.dispose();
    }
  });

  /// A missing file reads as no photo, so one stale path can't fail a list.
  static Future<Uint8List?> _photo(SupabaseClient db, String? path) async {
    if (path == null) return null;
    try {
      return await db.storage.from(_photos).download(path);
    } on StorageException catch (e) {
      if (e.statusCode == '404' || e.error == 'not_found') return null;
      rethrow;
    }
  }

  static Future<PatientProfile> _profile(
    SupabaseClient db,
    Map<String, dynamic> p,
  ) async => PatientProfile(
    patientId: p['patient_id'],
    fullName: p['full_name'],
    birthday: DateTime.parse(p['birthday']),
    startDate: DateTime.parse(p['start_date']),
    photo: await _photo(db, p['photo_path']),
    photoChangedAt: _time(p['photo_changed_at']),
  );

  Future<OtDetails> _ot(Map<String, dynamic> o) async => OtDetails(
    fullName: o['full_name'],
    credentials: o['credentials'],
    phone: o['phone'],
    email: o['email'],
    photo: await _photo(_db, o['photo_path']),
    clinic: (o['clinics'] as _Json)['name'],
  );

  static List<PlanVersion> _planHistory(Object? versions) => [
    for (final v in _rows(versions))
      (
        effectiveFrom: _time(v['effective_from'])!,
        plan: Plan(
          weekdays: {...(v['weekdays'] as List).cast<int>()},
          items: [
            for (final i in _rows(
              v['plan_items'],
            )..sort((a, b) => (a['position'] as int).compareTo(b['position'])))
              (
                exercise: i['exercise'] as String,
                difficultyLevel: i['difficulty_level'] as int,
                trials: i['trials'] as int,
                runs: i['runs'] as int,
              ),
          ],
        ),
      ),
  ]..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));

  static Map<String, dynamic> _planJson(Plan plan) => {
    'weekdays': plan.weekdays.toList()..sort(),
    'items': [
      for (final i in plan.items)
        {
          'exercise': i.exercise,
          'difficulty_level': i.difficultyLevel,
          'trials': i.trials,
          'runs': i.runs,
        },
    ],
  };

  /// The Patients the caller can read whose tablet has a session.
  Future<Set<String>> _pairedIds() async => {
    ...(await _db.rpc<List<dynamic>>('paired_patient_ids')).cast<String>(),
  };

  static RecordedRun _recordedRun(Map<String, dynamic> r) {
    final trials = _rows(r['trials']);
    final actions = [for (final t in trials) ..._rows(t['actions'])]
      ..sort(
        (a, b) =>
            _time(a['touchdown_at'])!.compareTo(_time(b['touchdown_at'])!),
      );
    return (
      session: fromCloudRow(SessionRow.fromJson, r['sessions']),
      run: fromCloudRow(ExerciseRunRow.fromJson, r),
      trials: [for (final t in trials) fromCloudRow(TrialRow.fromJson, t)]
        ..sort((a, b) => a.number.compareTo(b.number)),
      pauses: [
        for (final p in _rows(r['pauses'])) fromCloudRow(PauseRow.fromJson, p),
      ]..sort((a, b) => a.number.compareTo(b.number)),
      actions: [for (final a in actions) fromCloudRow(ActionRow.fromJson, a)],
      touchSamples: [
        for (final a in actions)
          ...[
            for (final s in _rows(a['touch_samples']))
              fromCloudRow(TouchSampleRow.fromJson, s),
          ]..sort((x, y) => x.sequence.compareTo(y.sequence)),
      ],
    );
  }

  static void _mustHaveUpdated(List<dynamic> rows) {
    if (rows.isEmpty) throw const CloudException(CloudFailure.denied);
  }

  // The tablet.

  @override
  Future<PatientProfile> lookUpPatient(String patientId, String setupPin) =>
      _asPatient(patientId, setupPin, (db) async {
        final p = await db
            .from('patient_profiles')
            .select()
            .eq('patient_id', patientId)
            .single();
        return _profile(db, p);
      });

  @override
  Future<void> pair(String patientId, String setupPin) => _mapErrors(() async {
    await _auth.signInWithPassword(
      email: patientEmail(patientId),
      password: setupPin,
    );
  });

  @override
  Future<void> unpair(String setupPin) async {
    final patientId = await pairedPatient();
    if (patientId == null) {
      throw const CloudException(CloudFailure.sessionEnded);
    }
    // Checks the PIN; signing out everywhere ends this tablet's session and
    // any left on a lost tablet, so the OT sees the Patient as not paired.
    await _asPatient(
      patientId,
      setupPin,
      (db) => db.auth.signOut(scope: SignOutScope.global),
    );
    await signOut();
  }

  @override
  Future<String?> pairedPatient() async =>
      patientIdOfEmail(_auth.currentUser?.email);

  @override
  Future<void> uploadRun(RecordedRun run) => _call(() async {
    if (run.session.patientId != await pairedPatient() ||
        run.run.outcome == null) {
      throw const CloudException(CloudFailure.denied);
    }
    // One transaction, so a run is in the cloud whole or not at all, and a
    // repeat adds nothing. shortcut: a Session goes up with its first run,
    // so a later end time isn't stored; add an update if the web app shows
    // it. shortcut: one request per run; split Touch Samples if a run's grow
    // past PostgREST's request size.
    await _db.rpc(
      'upload_run',
      params: {
        'recorded': {
          'session': toCloudRow(run.session),
          'run': toCloudRow(run.run),
          'trials': [for (final r in run.trials) toCloudRow(r)],
          'pauses': [for (final r in run.pauses) toCloudRow(r)],
          'actions': [for (final r in run.actions) toCloudRow(r)],
          'touch_samples': [for (final r in run.touchSamples) toCloudRow(r)],
        },
      },
    );
  });

  @override
  Future<void> setPatientPhoto(
    String patientId,
    Uint8List photo,
    DateTime changedAt,
  ) => _call(() async {
    // A file per change, so an older change arriving late never overwrites
    // a newer photo. shortcut: replaced files stay in Storage.
    final path = '$patientId/${changedAt.microsecondsSinceEpoch}.jpg';
    await _db.storage
        .from(_photos)
        .uploadBinary(
          path,
          photo,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );
    final at = changedAt.toUtc().toIso8601String();
    // The latest change wins: a newer stored photo is left alone.
    await _db
        .from('patient_profiles')
        .update({'photo_path': path, 'photo_changed_at': at})
        .eq('patient_id', patientId)
        .or('photo_changed_at.is.null,photo_changed_at.lte."$at"');
  });

  static const _patientColumns =
      'id, patient_profiles(*), plan_versions(weekdays, effective_from, '
      'plan_items(*))';

  @override
  Future<PatientState> patientState(String patientId) => _call(() async {
    final row = await _db
        .from('patients')
        .select(
          '$_patientColumns, ot_notes(text, updated_at), '
          'next_appointments(starts_at), ots(*, clinics(name))',
        )
        .eq('id', patientId)
        .maybeSingle();
    if (row == null) throw const CloudException(CloudFailure.denied);
    final note = row['ot_notes'] as _Json?;
    final appointment = row['next_appointments'] as _Json?;
    return (
      profile: await _profile(_db, row['patient_profiles']),
      paired: (await _pairedIds()).contains(patientId),
      planHistory: _planHistory(row['plan_versions']),
      otNote: note == null
          ? null
          : (
              text: note['text'] as String,
              updatedAt: _time(note['updated_at'])!,
            ),
      nextAppointment: _time(appointment?['starts_at']),
      ot: await _ot(row['ots']),
    );
  });

  @override
  Future<List<RecordedRun>> runs(String patientId) => _call(() async {
    // shortcut: pages of runs with all their rows embedded (the hosted
    // project returns at most 1000 top-level rows); fetch Touch Samples
    // per run if a page gets too big.
    const page = 50;
    final rows = <Map<String, dynamic>>[];
    while (true) {
      final got = await _db
          .from('exercise_runs')
          .select(
            '*, sessions!inner(*), pauses(*), '
            'trials(*, actions(*, touch_samples(*)))',
          )
          .eq('sessions.patient_id', patientId)
          .not('outcome', 'is', null)
          .order('started_at', ascending: true)
          .order('id', ascending: true)
          .range(rows.length, rows.length + page - 1);
      rows.addAll(got);
      if (got.length < page) break;
    }
    return [for (final r in rows) _recordedRun(r)];
  });

  // The OT web app.

  @override
  Future<void> signIn(String email, String password) => _mapErrors(() async {
    await _auth.signInWithPassword(email: email.trim(), password: password);
  });

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // The local session is cleared before the server is told, so offline
      // this still signs out.
    }
  }

  @override
  Future<bool> isSignedIn() async => _auth.currentSession != null;

  Future<Map<String, dynamic>> _myOt() async =>
      await _db
          .from('ots')
          .select('*, clinics(name)')
          .eq('auth_user_id', _auth.currentUser!.id)
          .maybeSingle() ??
      (throw const CloudException(CloudFailure.denied));

  @override
  Future<OtDetails> otDetails() => _call(() async => _ot(await _myOt()));

  @override
  Future<void> saveOtDetails(OtDetails details) => _call(() async {
    final ot = await _myOt();
    String? path = ot['photo_path'];
    final photo = details.photo;
    if (photo == null) {
      path = null;
    } else if (!listEquals(photo, await _photo(_db, path))) {
      path = '${ot['id']}/${DateTime.now().microsecondsSinceEpoch}.jpg';
      await _db.storage
          .from(_photos)
          .uploadBinary(
            path,
            photo,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
    }
    await _db
        .from('ots')
        .update({
          'full_name': details.fullName,
          'credentials': details.credentials,
          'phone': details.phone,
          'email': details.email,
          'photo_path': path,
        })
        .eq('id', ot['id']);
  });

  @override
  Future<List<PatientListRow>> patients() => _call(() async {
    final rows = await _db
        .from('patients')
        .select('$_patientColumns, sessions(exercise_runs(*))')
        .order('created_at', ascending: true)
        .order('id', ascending: true);
    final paired = await _pairedIds();
    return [
      for (final r in rows)
        (
          profile: await _profile(_db, r['patient_profiles']),
          paired: paired.contains(r['id']),
          planHistory: _planHistory(r['plan_versions']),
          runs: [
            for (final s in _rows(r['sessions']))
              for (final run in _rows(s['exercise_runs']))
                if (run['outcome'] != null)
                  fromCloudRow(ExerciseRunRow.fromJson, run),
          ]..sort((a, b) => a.startedAt.compareTo(b.startedAt)),
        ),
    ];
  });

  @override
  Future<({PatientProfile profile, String setupPin})> createPatient({
    required String fullName,
    required DateTime birthday,
    required DateTime startDate,
    Uint8List? photo,
    Plan? plan,
  }) => _call(() async {
    final response = await _db.functions.invoke(
      'create-patient',
      body: {
        'profile': {
          'full_name': fullName,
          'first_name': fullName.trim().split(RegExp(r'\s+')).first,
          'birthday': _date(birthday),
          'start_date': _date(startDate),
        },
        if (plan != null) 'plan': _planJson(plan),
      },
    );
    final data = response.data as Map<String, dynamic>;
    final patientId = data['patient_id'] as String;
    var profile = PatientProfile(
      patientId: patientId,
      fullName: fullName,
      birthday: birthday,
      startDate: startDate,
    );
    if (photo != null) {
      final changedAt = DateTime.now();
      try {
        await setPatientPhoto(patientId, photo, changedAt);
        profile = PatientProfile(
          patientId: patientId,
          fullName: fullName,
          birthday: birthday,
          startDate: startDate,
          photo: photo,
          photoChangedAt: changedAt,
        );
      } on CloudException {
        // The Patient exists now, and failing would make the OT add them
        // twice; the photo can be added on the Profile tab.
      }
    }
    return (profile: profile, setupPin: data['pin'] as String);
  });

  @override
  Future<void> updatePatient(
    String patientId, {
    required String fullName,
    required DateTime birthday,
    required DateTime startDate,
  }) => _call(() async {
    _mustHaveUpdated(
      await _db
          .from('patient_profiles')
          .update({
            'full_name': fullName,
            'first_name': fullName.trim().split(RegExp(r'\s+')).first,
            'birthday': _date(birthday),
            'start_date': _date(startDate),
          })
          .eq('patient_id', patientId)
          .select('patient_id'),
    );
  });

  @override
  Future<String> setupPin(String patientId) => _call(() async {
    final row = await _db
        .from('setup_pins')
        .select('pin')
        .eq('patient_id', patientId)
        .maybeSingle();
    return row?['pin'] as String? ??
        (throw const CloudException(CloudFailure.denied));
  });

  @override
  Future<String> resetSetupPin(String patientId) => _call(() async {
    final response = await _db.functions.invoke(
      'reset-pin',
      body: {'patient_id': patientId},
    );
    return (response.data as Map<String, dynamic>)['pin'] as String;
  });

  @override
  Future<void> setPlan(String patientId, Plan plan) => _call(() async {
    await _db.rpc(
      'save_plan',
      params: {'patient_id': patientId, ..._planJson(plan)},
    );
  });

  /// Updates the Patient's one row in [table], or inserts it if there is
  /// none. Not an upsert, which would need an update grant on patient_id.
  Future<void> _setPatientRow(
    String table,
    String patientId,
    Map<String, dynamic> values,
  ) async {
    final updated = await _db
        .from(table)
        .update(values)
        .eq('patient_id', patientId)
        .select('patient_id');
    if (updated.isEmpty) {
      await _db.from(table).insert({...values, 'patient_id': patientId});
    }
  }

  @override
  Future<void> setOtNote(String patientId, String text) => _call(
    () => _setPatientRow('ot_notes', patientId, {
      'text': text,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }),
  );

  @override
  Future<void> setNextAppointment(String patientId, DateTime? startsAt) =>
      _call(() async {
        if (startsAt == null) {
          await _db
              .from('next_appointments')
              .delete()
              .eq('patient_id', patientId);
        } else {
          await _setPatientRow('next_appointments', patientId, {
            'starts_at': startsAt.toUtc().toIso8601String(),
          });
        }
      });
}
