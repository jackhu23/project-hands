import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/models.dart';
import 'package:hands/ot_web/main.dart';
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

/// Navigates as a typed URL or a reload would.
Future<void> visit(WidgetTester tester, String location) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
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

  testWidgets('an OT with no Patients sees the no-Patients state', (
    tester,
  ) async {
    await pumpApp(tester, fake());

    await signIn(tester, 'demo-password');

    expect(find.text("You don't have any Patients yet."), findsOneWidget);
  });

  testWidgets('signing in returns to the deep link that asked for it', (
    tester,
  ) async {
    final backend = fake([
      patient('P-001', 'Evelyn Hart'),
      patient('P-003', 'Rosa Delgado'),
    ]);
    await pumpApp(tester, backend, at: '/patients/P-003/runs');

    await signIn(tester, 'demo-password');

    expect(find.text('P-003'), findsOneWidget);
  });

  testWidgets('a server failure at sign-in does not blame the password', (
    tester,
  ) async {
    final backend = fake()..failNext = CloudFailure.denied;
    await pumpApp(tester, backend, at: '/sign-in');

    await signIn(tester, 'demo-password');

    expect(find.text("Couldn't sign in. Try again."), findsOneWidget);
    expect(find.text('Email or password is wrong.'), findsNothing);
  });

  testWidgets('signing in again opens the last-viewed Patient', (tester) async {
    final backend = fake([
      patient('P-001', 'Evelyn Hart'),
      patient('P-002', 'Marcus Bell'),
    ])..signedIn = true;
    await pumpApp(tester, backend, at: '/patients/P-002/runs');

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await signIn(tester, 'demo-password');

    expect(find.text('P-002'), findsOneWidget);
  });

  testWidgets('a visit to / opens the Patient viewed last', (tester) async {
    final backend = fake([
      patient('P-001', 'Evelyn Hart'),
      patient('P-002', 'Marcus Bell'),
    ])..signedIn = true;
    await pumpApp(tester, backend, at: '/patients/P-002/runs');

    await visit(tester, '/');

    expect(find.text('P-002'), findsOneWidget);
  });

  for (final from in ['//other.site/x', 'https://other.site/x']) {
    testWidgets('signing in never follows ?from= to $from', (tester) async {
      final backend = fake([patient('P-001', 'Evelyn Hart')]);
      final at = Uri(path: '/sign-in', queryParameters: {'from': from});
      await pumpApp(tester, backend, at: at.toString());

      await signIn(tester, 'demo-password');

      expect(find.text('P-001'), findsOneWidget);
    });
  }

  testWidgets("a failed Patient list says it couldn't load", (tester) async {
    final backend = fake([patient('P-001', 'Evelyn Hart')])
      ..signedIn = true
      ..failNext = CloudFailure.offline;
    await pumpApp(tester, backend);

    expect(find.text("Couldn't load your Patients."), findsOneWidget);
  });

  testWidgets('signing out returns to Sign in and locks the pages', (
    tester,
  ) async {
    final backend = fake([patient('P-001', 'Evelyn Hart')])..signedIn = true;
    await pumpApp(tester, backend, at: '/patients/P-001/runs');

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(backend.signedIn, isFalse);
    expect(find.text('HANDS · FOR OTs'), findsOneWidget);
    await visit(tester, '/patients/P-001/runs');
    expect(find.text('HANDS · FOR OTs'), findsOneWidget);
  });

  testWidgets('Sign in holds up at 1280 wide, with an error showing', (
    tester,
  ) async {
    await pumpApp(tester, fake(), size: const Size(1280, 720));

    await signIn(tester, 'not-the-password');

    expect(find.text('Email or password is wrong.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('a reload keeps the path and the ?from= query', () {
    final url = Uri.parse(
      'https://ot.example/sign-in?from=/patients/P-002/runs',
    );

    expect(startLocation(url), '/sign-in?from=/patients/P-002/runs');
    expect(startLocation(Uri.parse('https://ot.example/')), '/');
  });
}
