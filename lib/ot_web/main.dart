import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import '../cloud/fake_cloud_backend.dart';
import '../models.dart';
import 'ot_web_app.dart';

/// The OT web app's entry point:
/// `fvm flutter run -d chrome -t lib/ot_web/main.dart`.
void main() {
  // Plain paths (/patients/P-001/runs), not #/, so links survive a reload.
  usePathUrlStrategy();
  final backend = demoBackend();
  runApp(
    OtWebApp(
      backend: backend,
      clinic: backend.ot.clinic,
      initialLocation: startLocation(Uri.base),
    ),
  );
}

/// The route a page load opens: the URL's path and query, so a reload of
/// `/sign-in?from=...` still knows where to go after sign-in.
String startLocation(Uri url) =>
    Uri(path: url.path, query: url.hasQuery ? url.query : null).toString();

// shortcut: the fake with synthetic demo data stands in for Supabase, so a
// reload signs the OT out; swap in the Supabase backend with #77.
/// Dana's demo account: sign in with dana.whitfield@example.com and
/// `demo-password`.
FakeCloudBackend demoBackend() {
  final backend = FakeCloudBackend(
    ot: const OtDetails(
      fullName: 'Dana Whitfield',
      credentials: 'OTR/L',
      phone: '(217) 555-0142',
      email: 'dana.whitfield@example.com',
      clinic: 'Demo Hand Therapy Clinic, Urbana',
    ),
    otPassword: 'demo-password',
  );
  for (final (id, name, born, started) in [
    ('P-001', 'Evelyn Hart', DateTime(1952, 3, 14), DateTime(2026, 10, 2)),
    ('P-002', 'Marcus Bell', DateTime(1961, 7, 30), DateTime(2026, 11, 18)),
    ('P-003', 'Rosa Delgado', DateTime(1948, 1, 5), DateTime(2026, 9, 9)),
  ]) {
    backend.patientsById[id] = FakePatient(
      PatientProfile(
        patientId: id,
        fullName: name,
        birthday: born,
        startDate: started,
      ),
      setupPin: '482913',
    );
  }
  return backend;
}
