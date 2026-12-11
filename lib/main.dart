import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'cloud/cloud_backend.dart';
import 'cloud/fake_cloud_backend.dart';
import 'database.dart';
import 'home_screen.dart';
import 'models.dart';
import 'pairing/pairing_screen.dart';
import 'sync/upload_outbox.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The run hides the system bars and restores this mode when it ends.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final database = HandsDatabase.onDevice();
  // shortcut: the Supabase backend (#77) isn't built, so the tablet runs on
  // an in-memory fake with one synthetic Patient (P-001, PIN 111111).
  final backend =
      FakeCloudBackend(
          ot: const OtDetails(
            fullName: 'Dana Whitfield',
            credentials: 'OTR/L',
            phone: '(217) 555-0142',
            email: 'dana.whitfield@example.com',
            clinic: 'Demo Hand Therapy Clinic, Urbana',
          ),
          otPassword: 'demo-password',
        )
        ..patientsById['P-001'] = FakePatient(
          PatientProfile(
            patientId: 'P-001',
            fullName: 'Evelyn Hart',
            birthday: DateTime(1952, 3, 14),
            startDate: DateTime(2026, 10, 2),
          ),
          setupPin: '111111',
        );
  // The fake forgets its session on restart, so keep a paired tablet paired.
  backend.pairedPatientId = (await database.launch());
  // Launch closed and queued any abandoned run; the outbox sends it, and
  // each run that ends from now on.
  final outbox = UploadOutbox(database, backend)..start();
  AppLifecycleListener(onResume: outbox.sendNow);
  runApp(await HandsApp.launch(database, backend, syncFailed: outbox.offline));
}

class HandsApp extends StatelessWidget {
  const HandsApp({
    super.key,
    required this.database,
    required this.backend,
    required this.patientId,
    this.unpairedByOt = false,
    this.syncFailed,
  });

  /// Launches as the tablet stands: on Home when this tablet has a paired
  /// Patient and a session, otherwise on Pairing.
  static Future<HandsApp> launch(
    HandsDatabase database,
    CloudBackend backend, {
    ValueListenable<bool>? syncFailed,
  }) async {
    final local = await database.launch();
    final session = await backend.pairedPatient();
    final paired = local != null && local == session;
    return HandsApp(
      database: database,
      backend: backend,
      patientId: paired ? local : null,
      // Patient data is still here but the session is gone: the OT ended it.
      unpairedByOt: local != null && !paired,
      syncFailed: syncFailed,
    );
  }

  final HandsDatabase database;
  final CloudBackend backend;

  /// Whether the OT ended the session, so Pairing says so.
  final bool unpairedByOt;

  /// Shows Home's offline note.
  final ValueListenable<bool>? syncFailed;

  /// The paired Patient's ID, or null before Pairing.
  final String? patientId;

  @override
  Widget build(BuildContext context) {
    final id = patientId;
    return MaterialApp(
      title: 'Project HANDS',
      theme: handsTheme,
      builder: handsSkeletonBuilder,
      home: id == null
          ? PairingScreen(
              database: database,
              backend: backend,
              unpairedByOt: unpairedByOt,
            )
          : HomeScreen(
              database: database,
              backend: backend,
              patientId: id,
              syncFailed: syncFailed,
            ),
    );
  }
}
