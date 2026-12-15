import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import '../cloud/supabase_cloud_backend.dart';
import 'ot_web_app.dart';

/// The OT web app's entry point, on the hosted Supabase project:
/// `fvm flutter run -d chrome -t lib/ot_web/main.dart
/// --dart-define-from-file=config/supabase.json`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Plain paths (/patients/P-001/runs), not #/, so links survive a reload.
  usePathUrlStrategy();
  final backend = await SupabaseCloudBackend.initialize();
  runApp(
    OtWebApp(
      backend: backend,
      // shortcut: the sign-in page can't read the Clinic before sign-in, so
      // it names the one demo Clinic; read it per deployment if there are more.
      clinic: 'Demo Hand Therapy Clinic, Urbana',
      initialLocation: startLocation(Uri.base),
    ),
  );
}

/// The route a page load opens: the URL's path and query, so a reload of
/// `/sign-in?from=...` still knows where to go after sign-in.
String startLocation(Uri url) =>
    Uri(path: url.path, query: url.hasQuery ? url.query : null).toString();
