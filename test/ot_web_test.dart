import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hands/cloud/cloud_backend.dart';
import 'package:hands/cloud/fake_cloud_backend.dart';
import 'package:hands/database.dart';
import 'package:hands/models.dart';
import 'package:hands/ot_web/main.dart';
import 'package:hands/ot_web/ot_web_app.dart';
import 'package:hands/ot_web/ot_shell.dart';
import 'package:hands/theme.dart';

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

/// Signed in, with Evelyn, Marcus and Rosa.
FakeCloudBackend three() => fake([
  patient('P-001', 'Evelyn Hart'),
  patient('P-002', 'Marcus Bell'),
  patient('P-003', 'Rosa Delgado'),
])..signedIn = true;

/// A completed Balloon Touch run, ended a minute after [at].
RecordedRun run(String id, DateTime at, {int level = 2, int trials = 20}) {
  final end = at.add(const Duration(minutes: 1));
  return (
    session: SessionRow(
      id: 's-$id',
      patientId: 'P-001',
      startedAt: at,
      endedAt: end,
    ),
    run: ExerciseRunRow(
      id: id,
      sessionId: 's-$id',
      exercise: 'Balloon Touch',
      difficultyLevel: level,
      balloonCount: trials,
      areaWidth: 1280,
      areaHeight: 800,
      startedAt: at,
      endedAt: end,
      outcome: RunOutcome.completed,
    ),
    trials: const [],
    pauses: const [],
    actions: const [],
    touchSamples: const [],
  );
}

/// Local midnight today: always today, never in the future.
DateTime today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// The sidebar's search field.
final search = inSidebar(find.byType(TextField));

/// Finds within the Patient-list sidebar.
Finder inSidebar(Finder f) =>
    find.descendant(of: find.byType(PatientSidebar), matching: f);

/// Text whose [part] is marked as a search match.
Finder marked(String part) => find.byWidgetPredicate(
  (w) =>
      w is RichText &&
      _spans(w.text).any(
        (s) =>
            s.text == part && s.style?.backgroundColor == HandsColors.redOnTeal,
      ),
);

Iterable<TextSpan> _spans(InlineSpan span) sync* {
  if (span is TextSpan) {
    yield span;
    for (final c in span.children ?? const <InlineSpan>[]) {
      yield* _spans(c);
    }
  }
}

String location(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .routerDelegate
        .currentConfiguration
        .uri
        .toString();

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

Future<void> signOut(WidgetTester tester) async {
  await tester.tap(find.text('Dana Whitfield'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sign out'));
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
    expect(location(tester), '/patients/P-001/runs');
  });

  testWidgets('an OT with no Patients sees the no-Patients state', (
    tester,
  ) async {
    await pumpApp(tester, fake());

    await signIn(tester, 'demo-password');

    expect(find.text('Welcome, Dana'), findsOneWidget);
    expect(
      inSidebar(
        find.text('No Patients yet. Add your first Patient to see them here.'),
      ),
      findsOneWidget,
    );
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

    expect(location(tester), '/patients/P-003/runs');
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

    await signOut(tester);
    await signIn(tester, 'demo-password');

    expect(location(tester), '/patients/P-002/runs');
  });

  testWidgets('a visit to / opens the Patient viewed last', (tester) async {
    final backend = fake([
      patient('P-001', 'Evelyn Hart'),
      patient('P-002', 'Marcus Bell'),
    ])..signedIn = true;
    await pumpApp(tester, backend, at: '/patients/P-002/runs');

    await visit(tester, '/');

    expect(location(tester), '/patients/P-002/runs');
  });

  for (final from in ['//other.site/x', 'https://other.site/x']) {
    testWidgets('signing in never follows ?from= to $from', (tester) async {
      final backend = fake([patient('P-001', 'Evelyn Hart')]);
      final at = Uri(path: '/sign-in', queryParameters: {'from': from});
      await pumpApp(tester, backend, at: at.toString());

      await signIn(tester, 'demo-password');

      expect(location(tester), '/patients/P-001/runs');
    });
  }

  testWidgets("a failed Patient list says it couldn't load", (tester) async {
    final backend = fake([patient('P-001', 'Evelyn Hart')])
      ..signedIn = true
      ..failNext = CloudFailure.offline;
    await pumpApp(tester, backend);

    expect(find.text("Couldn't load this"), findsOneWidget);
  });

  testWidgets('signing out returns to Sign in and locks the pages', (
    tester,
  ) async {
    final backend = fake([patient('P-001', 'Evelyn Hart')])..signedIn = true;
    await pumpApp(tester, backend, at: '/patients/P-001/runs');

    await signOut(tester);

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

  testWidgets('typing "ar" keeps Evelyn and Marcus, marks "ar", says 2 of 3', (
    tester,
  ) async {
    await pumpApp(tester, three());

    await tester.enterText(search, 'ar');
    await tester.pumpAndSettle();

    expect(inSidebar(find.text('Evelyn Hart')), findsOneWidget);
    expect(inSidebar(find.text('Marcus Bell')), findsOneWidget);
    expect(inSidebar(find.text('Rosa Delgado')), findsNothing);
    expect(inSidebar(marked('ar')), findsNWidgets(2));
    expect(find.text('2 of 3'), findsOneWidget);
  });

  testWidgets('"p-003" finds Rosa by Patient ID', (tester) async {
    await pumpApp(tester, three());

    await tester.enterText(search, 'p-003');
    await tester.pumpAndSettle();

    expect(inSidebar(find.text('Rosa Delgado')), findsOneWidget);
    expect(inSidebar(find.text('Evelyn Hart')), findsNothing);
    expect(inSidebar(marked('P-003')), findsOneWidget);
    expect(find.text('1 of 3'), findsOneWidget);
  });

  testWidgets('no match says so', (tester) async {
    await pumpApp(tester, three());

    await tester.enterText(search, 'zz');
    await tester.pumpAndSettle();

    expect(find.text('No Patients match "zz".'), findsOneWidget);
    expect(find.text('0 of 3'), findsOneWidget);
  });

  testWidgets('/ searches, arrows pick a Patient, Enter opens, Esc clears', (
    tester,
  ) async {
    await pumpApp(tester, three(), at: '/patients/P-001/runs');

    await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '/');
    await tester.pump();
    expect(tester.widget<TextField>(search).focusNode!.hasFocus, isTrue);
    await tester.enterText(search, 'ar');
    await tester.pump();
    // Evelyn is picked as you type; down moves to Marcus.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(location(tester), '/patients/P-002/runs');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(location(tester), '/patients/P-001/runs');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(inSidebar(find.text('Rosa Delgado')), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('Tab reaches the Patient rows and Enter opens one', (
    tester,
  ) async {
    await pumpApp(tester, three(), at: '/patients/P-001/runs');

    // Search, Add Patient, then the rows: Evelyn, Marcus, Rosa.
    for (var i = 0; i < 5; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(location(tester), '/patients/P-003/runs');
  });

  testWidgets('clicking a Patient opens their Runs tab, marked current', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, three(), at: '/patients/P-001/runs');

    await tester.tap(inSidebar(find.text('Rosa Delgado')));
    await tester.pumpAndSettle();

    expect(location(tester), '/patients/P-003/runs');
    expect(find.text('Rosa Delgado'), findsNWidgets(2));
    expect(
      tester.getSemantics(inSidebar(find.text('Rosa Delgado'))),
      containsSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('Runs')),
      containsSemantics(isLink: true, isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('Plan')),
      containsSemantics(isLink: true, isSelected: false),
    );
    semantics.dispose();
  });

  testWidgets('each tab is its own route', (tester) async {
    await pumpApp(tester, three(), at: '/patients/P-001/runs');

    for (final (label, path) in [
      ('Plan', 'plan'),
      ('Profile', 'profile'),
      ('Note & appointment', 'note'),
      ('Runs', 'runs'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(location(tester), '/patients/P-001/$path');
    }
    await visit(tester, '/patients/P-001/nonsense');
    expect(location(tester), '/patients/P-001/runs');
  });

  testWidgets("another OT's Patient ID opens your own Patient instead", (
    tester,
  ) async {
    await pumpApp(tester, three(), at: '/patients/P-404/runs');

    expect(location(tester), '/patients/P-001/runs');
  });
}
