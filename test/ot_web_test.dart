import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/models.dart';
import 'package:hands/ot_web/ot_web_app.dart';

const dana = OtDetails(
  fullName: 'Dana Whitfield',
  credentials: 'OTR/L',
  phone: '(217) 555-0142',
  email: 'dana.whitfield@example.com',
  clinic: 'Demo Hand Therapy Clinic, Urbana',
);

PatientProfile patient(String id, String name) => PatientProfile(
  patientId: id,
  fullName: name,
  birthday: DateTime(1952, 3, 14),
  startDate: DateTime(2026, 10, 2),
);

/// Dana's fake backend, signed out, with the given Patients.
FakeCloudBackend fake([List<PatientProfile> patients = const []]) {
  final backend = FakeCloudBackend(ot: dana, otPassword: 'demo-password');
  for (final p in patients) {
    backend.patientsById[p.patientId] = FakePatient(p, setupPin: '482913');
  }
  return backend;
}

Future<void> pumpApp(
  WidgetTester tester,
  FakeCloudBackend backend, {
  String at = '/',
  Size size = const Size(1440, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    OtWebApp(backend: backend, clinic: dana.clinic, initialLocation: at),
  );
  await tester.pumpAndSettle();
}

Future<void> signIn(WidgetTester tester, String password) async {
  await tester.enterText(find.bySemanticsLabel('Email'), dana.email);
  await tester.enterText(find.bySemanticsLabel('Password'), password);
  await tester.tap(find.text('Sign in').last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a signed-out visitor to a Patient page sees Sign in', (
    tester,
  ) async {
    await pumpApp(tester, fake(), at: '/patients/P-001/runs');

    expect(find.text('HANDS · FOR OTs'), findsOneWidget);
    expect(find.text('Forgot password? Ask your administrator.'), findsOne);
    expect(find.text(dana.clinic), findsOneWidget);
  });

  testWidgets('a wrong password shows a generic error and stays signed out', (
    tester,
  ) async {
    final backend = fake();
    await pumpApp(tester, backend, at: '/sign-in');

    await signIn(tester, 'not-the-password');

    expect(find.text('Email or password is wrong.'), findsOneWidget);
    expect(backend.signedIn, isFalse);
  });

  testWidgets('no connection says so', (tester) async {
    final backend = fake()..offline = true;
    await pumpApp(tester, backend, at: '/sign-in');

    await signIn(tester, 'demo-password');

    expect(find.text("Can't reach the server. Try again."), findsOneWidget);
  });

  testWidgets('the right password opens the first Patient', (tester) async {
    final backend = fake([
      patient('P-001', 'Evelyn Hart'),
      patient('P-002', 'Marcus Bell'),
    ]);
    await pumpApp(tester, backend);

    await signIn(tester, 'demo-password');

    expect(backend.signedIn, isTrue);
    expect(find.text('P-001'), findsOneWidget);
  });
}
