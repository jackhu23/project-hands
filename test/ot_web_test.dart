import 'dart:async';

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
import 'package:hands/ot_web/patient_facts.dart';
import 'package:hands/ot_web/patient_page.dart';
import 'package:hands/ot_web/note_tab.dart';
import 'package:hands/ot_web/plan_editor.dart';
import 'package:hands/ot_web/web_parts.dart';
import 'package:hands/profile/photo_source.dart';
import 'package:hands/theme.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'ot_web_demo.dart';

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
  PhotoSource? photos,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    OtWebApp(
      backend: backend,
      clinic: dana.clinic,
      initialLocation: at,
      photoSource: photos,
    ),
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

Future<void> openMyDetails(WidgetTester tester) async {
  await tester.tap(find.text('Dana Whitfield'));
  await tester.pumpAndSettle();
  // The menu focuses My details as it opens.
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pumpAndSettle();
}

class _Photos implements PhotoSource {
  @override
  Future<Uint8List?> takePhoto() async => null;

  @override
  Future<Uint8List?> chooseFromGallery() async => Uint8List.fromList([1, 2, 3]);
}

/// Navigates as a typed URL or a reload would.
Future<void> visit(WidgetTester tester, String location) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
  await tester.pumpAndSettle();
}

void main() {
  group('reflow', () {
    Future<void> resize(WidgetTester tester, double width) async {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpAndSettle();
    }

    final routes = {
      for (final tab in ['runs', 'plan', 'profile', 'note'])
        '/patients/P-001/$tab': 'the $tab tab',
      '/patients/new': 'Add Patient',
    };
    for (final width in [1280.0, 1199.0, 1100.0, 800.0, 768.0]) {
      for (final MapEntry(key: route, value: name) in routes.entries) {
        testWidgets('$name has no overflow at $width px', (tester) async {
          await pumpApp(
            tester,
            demoBackend()..signedIn = true,
            at: route,
            size: Size(width, 900),
          );

          // An overflow is reported as an exception while laying out.
          expect(tester.takeException(), isNull);
          if (route.contains('P-001')) {
            for (final tab in patientTabs.values) {
              expect(find.text(tab.$1), findsWidgets);
            }
          }
        });
      }

      testWidgets('the Run summary has no overflow at $width px', (
        tester,
      ) async {
        final backend = demoBackend()..signedIn = true;
        final id = backend.patientsById['P-001']!.runs.keys.first;
        await pumpApp(
          tester,
          backend,
          at: '/patients/P-001/runs/$id',
          size: Size(width, 900),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('BALLOONS POPPED'), findsOne);
      });
    }

    testWidgets('the sidebar narrows beside the page instead of moving', (
      tester,
    ) async {
      await pumpApp(tester, three(), at: '/patients/P-001/runs');
      final sidebar = find.byType(PatientSidebar);
      final page = find.byType(PatientPage);
      expect(tester.getSize(sidebar).width, HandsSizes.webSidebarW);

      for (final width in [1199.0, 1100.0, 768.0]) {
        await resize(tester, width);
        expect(tester.getSize(sidebar).width, 240.0);
        expect(
          tester.getTopRight(sidebar).dx,
          lessThanOrEqualTo(tester.getTopLeft(page).dx),
        );
      }
    });

    testWidgets('search text and focus survive a resize', (tester) async {
      await pumpApp(tester, three(), at: '/patients/P-001/runs');
      await tester.enterText(search, 'Ros');
      await tester.pumpAndSettle();
      expect(find.text('1 of 3'), findsOne);

      await resize(tester, 1100);
      await resize(tester, 1440);

      expect(find.text('1 of 3'), findsOne);
      expect(tester.widget<TextField>(search).focusNode!.hasFocus, isTrue);
    });

    testWidgets('unsaved Plan edits survive a resize across 760 px', (
      tester,
    ) async {
      await pumpApp(tester, three(), at: '/patients/P-001/plan');
      await tester.tap(find.text('Add Plan item'));
      await tester.pumpAndSettle();
      expect(find.text('Unsaved changes'), findsOne);

      for (final width in [1100.0, 800.0, 1100.0, 1440.0]) {
        await resize(tester, width);
        expect(find.text('Unsaved changes'), findsOne, reason: '$width');
        expect(
          find.text('No Plan yet. Add the first Plan item.'),
          findsNothing,
          reason: '$width',
        );
      }
    });

    testWidgets('a Plan item keeps its row and headings at 1280 px', (
      tester,
    ) async {
      await pumpApp(
        tester,
        three(),
        at: '/patients/P-001/plan',
        size: const Size(1280, 900),
      );
      await tester.tap(find.text('Add Plan item'));
      await tester.pumpAndSettle();

      expect(find.text('DIFFICULTY LEVEL'), findsOne);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('trials'))).dy,
        lessThan(tester.getBottomLeft(find.text('Balloon Touch')).dy + 20),
      );
    });

    testWidgets('the Plan preview drops below the editor under 760 px', (
      tester,
    ) async {
      await pumpApp(tester, three(), at: '/patients/P-001/plan');
      final editor = find.byType(PlanEditor);
      final preview = find.byType(PlanPreview);
      expect(
        tester.getTopLeft(preview).dy,
        lessThan(tester.getBottomLeft(editor).dy),
      );

      await resize(tester, 800);

      expect(
        tester.getTopLeft(preview).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(editor).dy),
      );
    });

    testWidgets('a note being typed keeps its text and focus across 760 px', (
      tester,
    ) async {
      await pumpApp(tester, three(), at: '/patients/P-001/note');
      final field = find
          .descendant(
            of: find.byType(NoteTab),
            matching: find.byType(TextField),
          )
          .first;
      await tester.enterText(field, 'Squeeze the ball daily');
      await tester.pumpAndSettle();
      EditableText editable() => tester.widget(
        find.descendant(of: field, matching: find.byType(EditableText)),
      );
      expect(editable().focusNode.hasFocus, isTrue);

      await resize(tester, 800);

      expect(editable().controller.text, 'Squeeze the ball daily');
      expect(editable().focusNode.hasFocus, isTrue);
      // The preview is below its card.
      final eyebrow = find.text('PREVIEW · ON THE TABLET').first;
      expect(
        tester.getTopLeft(eyebrow).dx,
        tester.getTopLeft(find.byType(NoteTab)).dx,
      );
    });

    testWidgets('Save appointment stays at the right of its row', (
      tester,
    ) async {
      await pumpApp(tester, three(), at: '/patients/P-001/note');
      final save = find.text('Save appointment');
      final before = tester.getTopRight(save).dx;
      final card = find.ancestor(of: save, matching: find.byType(WebCard));
      expect(tester.getTopRight(card.first).dx - before, lessThan(60));
    });
  });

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
    final semantics = tester.ensureSemantics();
    final backend = _FailPatientsOnce(fake([patient('P-001', 'Evelyn Hart')]));
    await pumpApp(tester, backend);

    expect(find.text("Couldn't load this"), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Try again')),
      isSemantics(isButton: true),
    );
    // The OT's details loaded, so the account menu works.
    await signOut(tester);
    expect(backend.signedIn, isFalse);
    semantics.dispose();
  });

  testWidgets("Try again reloads the list, even if the OT's details failed", (
    tester,
  ) async {
    final backend = fake([patient('P-001', 'Evelyn Hart')])
      ..signedIn = true
      ..failNext = CloudFailure.offline;
    await pumpApp(tester, backend);

    expect(find.text("Couldn't load this"), findsOneWidget);
    // Still a way out.
    expect(inSidebar(find.text('Sign out')), findsOne);
    expect(
      find.text(
        "We couldn't reach the server. Check your connection and try again. "
        'Nothing has been lost.',
      ),
      findsOne,
    );

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load this"), findsNothing);
    expect(location(tester), '/patients/P-001/runs');
    expect(inSidebar(find.text('Evelyn Hart')), findsOne);
  });

  testWidgets('a slow load shows skeletons, but only after 300 ms', (
    tester,
  ) async {
    final backend = _Slow(three());
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      OtWebApp(backend: backend, clinic: dana.clinic, initialLocation: '/'),
    );
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 250));
    expect(find.bySemanticsLabel('Loading'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Loading'), findsOne);
    expect(inSidebar(find.text('…')), findsOne);
    // Bones are the skeleton fill.
    bool fill(Color c) => find
        .descendant(
          of: find.bySemanticsLabel('Loading'),
          matching: find.byWidgetPredicate((w) {
            if (w is! Container) return false;
            final d = w.decoration;
            return d is BoxDecoration && d.color == c;
          }),
        )
        .evaluate()
        .isNotEmpty;
    expect(fill(HandsColors.skeleton), isTrue);
    final effect = SkeletonizerConfig.maybeOf(
      tester.element(find.byType(Scaffold).first),
    )!.resolveEffect(Brightness.light);
    expect(effect, isA<ShimmerEffect>());
    expect((effect as ShimmerEffect).colors.first, HandsColors.skeleton);

    backend.gate.complete();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Loading'), findsNothing);
    expect(location(tester), '/patients/P-001/runs');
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

    final announced = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
      SystemChannels.accessibility,
      (message) async {
        final data = (message as Map)['data'] as Map;
        announced.add(data['message'] as String);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
            SystemChannels.accessibility,
            null,
          ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.slash, character: '/');
    await tester.pump();
    expect(tester.widget<TextField>(search).focusNode!.hasFocus, isTrue);
    await tester.enterText(search, 'ar');
    await tester.pump();
    // Evelyn is picked as you type; down moves to Marcus.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    expect(announced.last, 'Marcus Bell, P-002, 2 of 2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(location(tester), '/patients/P-002/runs');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.testTextInput.receiveAction(TextInputAction.done);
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

  testWidgets('the OT can sign out with the keyboard alone', (tester) async {
    final backend = three();
    await pumpApp(tester, backend, at: '/patients/P-001/runs');

    // Search, Add Patient, three rows, then the account button.
    for (var i = 0; i < 6; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(backend.signedIn, isFalse);
    expect(find.text('HANDS · FOR OTs'), findsOneWidget);
  });

  testWidgets('search keeps its name for screen readers after typing', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, three());

    await tester.enterText(search, 'ar');
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.byType(EditableText)),
      isSemantics(label: 'Search Patients', isTextField: true),
    );
    semantics.dispose();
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
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('Runs')),
      isSemantics(isLink: true, isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('Plan')),
      isSemantics(isLink: true, isSelected: false),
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

  testWidgets("a Patient ID not in the list doesn't replace the last viewed", (
    tester,
  ) async {
    await pumpApp(tester, three(), at: '/patients/P-002/runs');

    await visit(tester, '/patients/P-404/runs');

    expect(location(tester), '/patients/P-002/runs');
  });

  group('from the backend', () {
    // Plan items: Level 2 · 20 Trials ×2 and Level 3 · 10 Trials ×1.
    final everyDay = Plan(
      weekdays: {1, 2, 3, 4, 5, 6, 7},
      items: [
        (exercise: 'Balloon Touch', difficultyLevel: 2, trials: 20, runs: 2),
        (exercise: 'Balloon Touch', difficultyLevel: 3, trials: 10, runs: 1),
      ],
    );
    final longAgo = DateTime(2026, 1, 1);

    FakeCloudBackend seeded() {
      final backend = fake([
        patient('P-001', 'Evelyn Hart'),
        patient('P-002', 'Marcus Bell'),
        patient('P-003', 'Rosa Delgado'),
        patient('P-004', 'Ana Ruiz'),
      ])..signedIn = true;
      final p = backend.patientsById;
      // Everyone but Marcus has a tablet.
      for (final id in ['P-001', 'P-003', 'P-004']) {
        p[id]!.paired = true;
      }
      p['P-001']!.planHistory.add((effectiveFrom: longAgo, plan: everyDay));
      p['P-001']!.runs['e1'] = run('e1', today());
      p['P-002']!.runs['m1'] = run(
        'm1',
        DateTime.now().subtract(const Duration(days: 4, minutes: 1)),
      );
      // Rosa's Plan skips today.
      final tomorrow = DateTime.now().weekday % 7 + 1;
      p['P-003']!.planHistory.add((
        effectiveFrom: longAgo,
        plan: Plan(weekdays: {tomorrow}, items: everyDay.items),
      ));
      p['P-004']!.planHistory.add((
        effectiveFrom: longAgo,
        plan: Plan(weekdays: everyDay.weekdays, items: [everyDay.items.last]),
      ));
      p['P-004']!.runs['a1'] = run('a1', today(), level: 3, trials: 10);
      return backend;
    }

    testWidgets("each row shows today's progress, last active and Streak", (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(tester, seeded(), at: '/patients/P-001/runs');

      expect(inSidebar(find.text('P-001 · 1 of 3 done today')), findsOne);
      expect(inSidebar(find.text('P-002 · Not paired yet')), findsOne);
      expect(inSidebar(find.text('P-003 · Rest day')), findsOne);
      expect(inSidebar(find.text('P-004 · All done today')), findsOne);
      expect(rowLabel(tester, 'Ana Ruiz'), contains('1-day streak'));
      expect(rowLabel(tester, 'Evelyn Hart'), isNot(contains('streak')));
      semantics.dispose();
      final inactive = tester.widget<Text>(
        inSidebar(find.text('Active 4 days ago')),
      );
      expect(inactive.style!.color, HandsColors.redOnTeal);
    });

    testWidgets('Patients needing attention come first', (tester) async {
      await pumpApp(tester, seeded(), at: '/patients/P-001/runs');

      // Marcus: no Plan and inactive. The rest by name.
      final names = [
        for (final name in [
          'Marcus Bell',
          'Ana Ruiz',
          'Evelyn Hart',
          'Rosa Delgado',
        ])
          tester.getTopLeft(inSidebar(find.text(name))).dy,
      ];
      expect(names, orderedEquals([...names]..sort()));
      final semantics = tester.ensureSemantics();
      expect(rowLabel(tester, 'Marcus Bell'), contains('Needs attention'));
      expect(rowLabel(tester, 'Evelyn Hart'), isNot(contains('attention')));
      semantics.dispose();
    });

    testWidgets('the header shows who the Patient is and how they are doing', (
      tester,
    ) async {
      await pumpApp(tester, seeded(), at: '/patients/P-002/runs');
      final now = DateTime.now();
      final age =
          now.year - 1952 - (now.isBefore(DateTime(now.year, 3, 14)) ? 1 : 0);

      expect(find.text('Marcus Bell'), findsNWidgets(2));
      expect(
        find.text('P-002 · Age $age · Practising since Oct 2, 2026'),
        findsOne,
      );
      expect(find.text('No streak yet'), findsOne);
      // The sidebar row and the header chip.
      expect(find.text('Active 4 days ago'), findsNWidgets(2));
      expect(find.text('Not paired'), findsOne);
    });

    testWidgets('the header counts the Streak', (tester) async {
      await pumpApp(tester, seeded(), at: '/patients/P-004/runs');

      expect(find.text('1-day streak'), findsOne);
    });
  });

  testWidgets("the demo shows Dana's Patients as the spec seeds them", (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, demoBackend()..signedIn = true);

    expect(location(tester), '/patients/P-001/runs');
    expect(inSidebar(find.text('P-001 · 1 of 3 done today')), findsOne);
    expect(rowLabel(tester, 'Evelyn Hart'), contains('12-day streak'));
    expect(inSidebar(find.text('P-002 · No plan')), findsOne);
    expect(inSidebar(find.text('Active 4 days ago')), findsOne);
    final rosa = [1, 3, 5].contains(DateTime.now().weekday)
        ? 'P-003 · 0 of 1 done today'
        : 'P-003 · Rest day';
    expect(inSidebar(find.text(rosa)), findsOne);
    expect(rowLabel(tester, 'Rosa Delgado'), contains('4-day streak'));
    semantics.dispose();
  });

  test('inactive means 3 days or more since the last run ended', () {
    final now = DateTime.now();
    PatientFacts lastEnded(Duration ago) => patientFacts((
      profile: patient('P-001', 'Evelyn Hart'),
      paired: false,
      planHistory: const [],
      // run() ends a minute after it starts.
      runs: [run('r', now.subtract(ago + const Duration(minutes: 1))).run],
    ), now);

    expect(lastEnded(const Duration(days: 2, hours: 23)).inactive, isFalse);
    expect(lastEnded(const Duration(days: 3)).inactive, isTrue);
    expect(lastEnded(const Duration(days: 3)).active, 'Active 3 days ago');
  });
  group('My details', () {
    testWidgets('opens from the account menu with the OT as they are', (
      tester,
    ) async {
      await pumpApp(tester, three());
      await openMyDetails(tester);

      final fields = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      expect(
        [
          for (final f in fields.evaluate())
            (f.widget as TextField).controller!.text,
        ],
        [dana.fullName, dana.credentials, dana.phone, dana.email, dana.clinic],
      );
      // The Clinic is set by the administrator.
      expect(tester.widget<TextField>(fields.last).enabled, isFalse);
      expect(find.text('Set by your administrator.'), findsOne);
      expect(find.text('WHAT PATIENTS SEE'), findsOne);
    });

    testWidgets('Save details updates the OT in the fake, not the Clinic', (
      tester,
    ) async {
      final backend = three();
      await pumpApp(tester, backend, photos: _Photos());
      await openMyDetails(tester);

      await tester.enterText(
        find.bySemanticsLabel('Full name'),
        'Dana Whitfield-Reyes',
      );
      await tester.enterText(find.bySemanticsLabel('Phone'), '(217) 555-0199');
      // The preview follows what is typed.
      expect(find.text('(217) 555-0199'), findsWidgets);
      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save details'));
      await tester.pumpAndSettle();

      expect(backend.ot.fullName, 'Dana Whitfield-Reyes');
      expect(backend.ot.phone, '(217) 555-0199');
      expect(backend.ot.photo, [1, 2, 3]);
      expect(backend.ot.clinic, dana.clinic);
      expect(find.text('Save details'), findsNothing);
      // The sidebar shows the new name without a reload.
      expect(inSidebar(find.text('Dana Whitfield-Reyes')), findsOne);
    });

    testWidgets('Cancel closes without saving', (tester) async {
      final backend = three();
      await pumpApp(tester, backend);
      await openMyDetails(tester);

      await tester.enterText(
        find.bySemanticsLabel('Full name'),
        'Someone Else',
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Save details'), findsNothing);
      expect(backend.ot.fullName, 'Dana Whitfield');
    });

    testWidgets('a failed save says so and keeps what was typed', (
      tester,
    ) async {
      final backend = three();
      await pumpApp(tester, backend);
      await openMyDetails(tester);

      await tester.enterText(
        find.bySemanticsLabel('Full name'),
        'Someone Else',
      );
      backend.failNext = CloudFailure.offline;
      await tester.tap(find.text('Save details'));
      await tester.pumpAndSettle();

      expect(
        find.text("Couldn't save. Check your connection and try again."),
        findsOne,
      );
      expect(find.text('Save details'), findsOne);
      expect(backend.ot.fullName, 'Dana Whitfield');
    });

    testWidgets('cannot be dismissed while saving', (tester) async {
      final backend = _SlowSave(three());
      await pumpApp(tester, backend);
      await openMyDetails(tester);

      await tester.enterText(find.bySemanticsLabel('Full name'), 'Dana Reyes');
      await tester.tap(find.text('Save details'));
      await tester.pump();
      expect(
        tester
            .widget<IconButton>(
              find.ancestor(
                of: find.byTooltip('Close'),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Cancel'));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Save details'), findsOne);

      backend.gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Save details'), findsNothing);
      expect(inSidebar(find.text('Dana Reyes')), findsOne);
    });

    testWidgets('a blank name is not saved', (tester) async {
      final backend = three();
      await pumpApp(tester, backend);
      await openMyDetails(tester);

      await tester.enterText(find.bySemanticsLabel('Full name'), '  ');
      await tester.tap(find.text('Save details'));
      await tester.pumpAndSettle();

      expect(find.text('Enter your name.'), findsOne);
      expect(backend.ot.fullName, 'Dana Whitfield');
    });

    testWidgets('Tab stays in the dialog and focus returns to the account '
        'button on close', (tester) async {
      await pumpApp(tester, three());
      await openMyDetails(tester);

      // More Tabs than there are controls: focus never reaches the sidebar.
      for (var i = 0; i < 14; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = FocusManager.instance.primaryFocus!.context!;
        expect(
          focused.findAncestorWidgetOfExactType<Dialog>(),
          isNotNull,
          reason: 'Tab $i left the dialog',
        );
      }

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Save details'), findsNothing);

      // Focus is back on the account button: Enter opens its menu again.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('My details'), findsOne);
    });
  });
}

/// The screen-reader label of a Patient's sidebar row; needs semantics on.
String rowLabel(WidgetTester tester, String name) =>
    tester.getSemantics(inSidebar(find.text(name))).label;

/// Fails only the first Patient list load, as offline.
class _FailPatientsOnce extends FakeCloudBackend {
  _FailPatientsOnce(FakeCloudBackend from)
    : super(ot: from.ot, otPassword: from.otPassword) {
    signedIn = true;
    patientsById.addAll(from.patientsById);
  }

  var _failed = false;

  @override
  Future<List<PatientListRow>> patients() async {
    if (!_failed) {
      _failed = true;
      throw const CloudException(CloudFailure.offline);
    }
    return super.patients();
  }
}

/// Holds the Patient list back until [gate] completes.
class _Slow extends FakeCloudBackend {
  _Slow(FakeCloudBackend from)
    : super(ot: from.ot, otPassword: from.otPassword) {
    signedIn = from.signedIn;
    patientsById.addAll(from.patientsById);
  }

  final gate = Completer<void>();

  @override
  Future<List<PatientListRow>> patients() async {
    await gate.future;
    return super.patients();
  }
}

/// Holds a save back until [gate] completes.
class _SlowSave extends FakeCloudBackend {
  _SlowSave(FakeCloudBackend from)
    : super(ot: from.ot, otPassword: from.otPassword) {
    signedIn = from.signedIn;
    patientsById.addAll(from.patientsById);
  }

  final gate = Completer<void>();

  @override
  Future<void> saveOtDetails(OtDetails details) async {
    await gate.future;
    return super.saveOtDetails(details);
  }
}
