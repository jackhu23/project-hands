import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/supabase_cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fake_cloud_backend_test.dart' show endedRun;

// The Supabase backend itself talks to the network and is checked by hand
// (tool/supabase_check_test.dart); these cover the pure mapping it relies on.
void main() {
  final run = endedRun('r1', start: DateTime(2026, 12, 8, 9, 12, 0, 123, 456));

  test('a recorded row goes up as its cloud columns, with UTC times', () {
    final row = toCloudRow(run.run);
    expect(row['session_id'], 's-r1');
    expect(row['area_width'], 1000);
    expect(row['outcome'], 'completed');
    expect(row['started_at'], run.run.startedAt.toUtc().toIso8601String());
    expect(row['started_at'], endsWith('.123456Z'));
  });

  test('every recorded row comes back from the cloud unchanged', () {
    // The cloud sends whole doubles as JSON integers.
    final runRow = toCloudRow(run.run)..['area_width'] = 1000;
    expect(fromCloudRow(ExerciseRunRow.fromJson, runRow), run.run);
    expect(
      fromCloudRow(SessionRow.fromJson, toCloudRow(run.session)),
      run.session,
    );
    expect(
      fromCloudRow(TrialRow.fromJson, toCloudRow(run.trials.single)),
      run.trials.single,
    );
    expect(
      fromCloudRow(ActionRow.fromJson, toCloudRow(run.actions.single)),
      run.actions.single,
    );
    final sample = run.touchSamples.first;
    expect(fromCloudRow(TouchSampleRow.fromJson, toCloudRow(sample)), sample);
    final pause = PauseRow(
      exerciseRunId: 'r1',
      number: 1,
      pausedAt: DateTime(2026, 12, 8, 9, 12, 30),
    );
    expect(fromCloudRow(PauseRow.fromJson, toCloudRow(pause)), pause);
  });

  test('client errors map to the failure the apps need', () {
    const wrong = CloudFailure.wrongCredentials;
    const offline = CloudFailure.offline;
    const ended = CloudFailure.sessionEnded;
    const denied = CloudFailure.denied;
    final cases = <Object, CloudFailure>{
      const AuthApiException(
        '',
        statusCode: '400',
        code: 'invalid_credentials',
      ): wrong,
      const AuthApiException(
        '',
        statusCode: '400',
        code: 'email_not_confirmed',
      ): denied,
      const AuthApiException(
        '',
        statusCode: '429',
        code: 'over_request_rate_limit',
      ): offline,
      AuthRetryableFetchException(): offline,
      const AuthApiException(
        '',
        statusCode: '400',
        code: 'refresh_token_not_found',
      ): ended,
      const AuthApiException('', statusCode: '403', code: 'session_not_found'):
          ended,
      const AuthApiException('', statusCode: '401'): ended,
      AuthSessionMissingException(): ended,
      ClientException('no network'): offline,
      TimeoutException('slow'): offline,
      const PostgrestException(message: '', code: 'PGRST301'): ended,
      const PostgrestException(message: '', code: '42501'): denied,
      // A gateway error puts the HTTP status in code.
      const PostgrestException(message: '', code: '503'): offline,
      const PostgrestException(message: '', code: 'PGRST000'): offline,
      const PostgrestException(message: '', code: 'PGRST003'): offline,
      const PostgrestException(message: '', code: '57014'): offline,
      const PostgrestException(message: '', code: 'PGRST116'): denied,
      const FunctionsFetchException(): offline,
      const FunctionsHttpException(status: 401): ended,
      const FunctionsHttpException(status: 403): denied,
      const FunctionsHttpException(status: 429): offline,
      const FunctionsHttpException(status: 500): offline,
      // storage_client puts the error's type here when no response came back.
      const StorageException('', statusCode: 'ClientException'): offline,
      const StorageException(''): offline,
      const StorageException('', statusCode: '503'): offline,
      const StorageException('', statusCode: '401'): ended,
      const StorageException('', statusCode: '403'): denied,
      const CloudException(denied): denied,
    };
    for (final MapEntry(key: error, value: failure) in cases.entries) {
      expect(SupabaseCloudBackend.failureOf(error), failure, reason: '$error');
    }
    expect(SupabaseCloudBackend.failureOf(StateError('a bug')), isNull);
  });

  test("a Patient's sign-in email and Patient ID map both ways", () {
    expect(patientEmail('P-004'), 'p-004@patients.hands.invalid');
    expect(patientIdOfEmail('p-004@patients.hands.invalid'), 'P-004');
    expect(patientIdOfEmail('dana.whitfield@example.com'), isNull);
    expect(patientIdOfEmail(null), isNull);
  });
}
