import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'cloud/cloud_backend.dart';
import 'cloud/supabase_cloud_backend.dart';
import 'database.dart';
import 'home_screen.dart';
import 'pairing/pairing_screen.dart';
import 'sync/upload_outbox.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The run hides the system bars and restores this mode when it ends.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final database = HandsDatabase.onDevice();
  // The hosted project; run with
  // --dart-define-from-file=config/supabase.json. Tests use the fake.
  final backend = await SupabaseCloudBackend.initialize();
  // Launch closed and queued any abandoned run; the outbox sends it, and
  // each run that ends from now on.
  final outbox = UploadOutbox(database, backend)..start();
  AppLifecycleListener(onResume: outbox.sendNow);
  runApp(await HandsApp.launch(database, backend, outbox: outbox));
}

class HandsApp extends StatelessWidget {
  const HandsApp({
    super.key,
    required this.database,
    required this.backend,
    required this.patientId,
    this.unpairedByOt = false,
    this.outbox,
  });

  /// Launches as the tablet stands: on Home when this tablet has a paired
  /// Patient and a session, otherwise on Pairing.
  static Future<HandsApp> launch(
    HandsDatabase database,
    CloudBackend backend, {
    UploadOutbox? outbox,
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
      outbox: outbox,
    );
  }

  final HandsDatabase database;
  final CloudBackend backend;

  /// Whether the OT ended the session, so Pairing says so.
  final bool unpairedByOt;

  /// Sends ended runs; its failures show Home's offline note.
  final UploadOutbox? outbox;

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
              outbox: outbox,
            ),
    );
  }
}
