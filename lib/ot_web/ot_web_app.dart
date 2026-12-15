import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../cloud/cloud_backend.dart';
import '../profile/photo_source.dart';
import '../theme.dart';
import 'add_patient_page.dart';
import 'before_unload.dart';
import 'ot_shell.dart';
import 'patient_page.dart';
import 'sign_in_screen.dart';

/// The OT web app (ADR 0004): URL routes, with every page but Sign in
/// behind the OT's sign-in.
class OtWebApp extends StatefulWidget {
  const OtWebApp({
    super.key,
    required this.backend,
    required this.clinic,
    this.initialLocation = '/',
    this.photoSource,
  });

  /// Where My details gets a new photo; the device gallery if null.
  final PhotoSource? photoSource;

  final CloudBackend backend;

  /// Shown on Sign in, before the OT's own Clinic is known.
  final String clinic;

  /// Where the app opens; in the browser, the URL it was loaded at.
  final String initialLocation;

  @override
  State<OtWebApp> createState() => _OtWebAppState();
}

class _OtWebAppState extends State<OtWebApp> {
  // shortcut: kept in memory, so a reload forgets it; store it in the browser
  // once the Supabase session (#77) survives a reload too.
  String? _lastViewed;

  // shortcut: kept in memory, so a reload drops the NEW tags; becomes a
  // created-at on the Patient once the Supabase backend (#77) has one.
  final _added = <String>{};

  Future<void> _signOut(BuildContext context) async {
    await widget.backend.signOut();
    if (context.mounted) context.go('/sign-in');
  }

  // Set by a tab with edits that leaving would lose.
  final _unsaved = ValueNotifier(false);
  final _navigator = GlobalKey<NavigatorState>();
  late final void Function() _stopGuardingClose;

  @override
  void initState() {
    super.initState();
    _stopGuardingClose = guardBrowserClose(() => _unsaved.value);
  }

  Future<OnEnterResult> _confirmLeave(
    BuildContext _,
    GoRouterState current,
    GoRouterState next,
    GoRouter router,
  ) async {
    // Same page (the Plan tab link, Edit Plan): nothing is left behind.
    if (!_unsaved.value || next.uri.path == current.uri.path) {
      return const Allow();
    }
    final leave = await showDialog<bool>(
      context: _navigator.currentContext!,
      builder: (context) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: const Text("Your changes haven't been saved."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (leave != true) return const Block.stop();
    _unsaved.value = false;
    return const Allow();
  }

  late final GoRouter _router = GoRouter(
    navigatorKey: _navigator,
    onEnter: _confirmLeave,
    initialLocation: widget.initialLocation,
    redirect: (context, state) async {
      final signedIn = await widget.backend.isSignedIn();
      final atSignIn = state.matchedLocation == '/sign-in';
      if (!signedIn && !atSignIn) {
        final from = state.uri.toString();
        return from == '/'
            ? '/sign-in'
            : Uri(path: '/sign-in', queryParameters: {'from': from}).toString();
      }
      if (signedIn && atSignIn) {
        final from = state.uri.queryParameters['from'];
        // Only a path in this app, never another site.
        final local = from != null && from.startsWith('/');
        return local && !from.startsWith('//') ? from : '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => SignInScreen(
          backend: widget.backend,
          clinic: widget.clinic,
          // Re-runs the redirect, which now lets the OT in.
          onSignedIn: () => GoRouter.of(context).refresh(),
        ),
      ),
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => _shell(
          context,
          state,
          Landing(
            lastViewed: _lastViewed,
            onAddPatient: () => context.go('/patients/new'),
          ),
        ),
      ),
      GoRoute(
        path: '/patients/new',
        pageBuilder: (context, state) => _shell(
          context,
          state,
          AddPatientPage(
            backend: widget.backend,
            photoSource: widget.photoSource ?? DevicePhotoSource(),
            unsaved: _unsaved,
            onAdded: _added.add,
          ),
        ),
      ),
      GoRoute(
        path: '/patients/:id/added',
        pageBuilder: (context, state) => _shell(
          context,
          state,
          PatientAddedPage(
            key: ValueKey(state.pathParameters['id']),
            patientId: state.pathParameters['id']!,
            // Null after a reload or on a link: the PIN is shown once.
            added: switch (state.extra) {
              final AddedPatient a
                  when a.profile.patientId == state.pathParameters['id'] =>
                a,
              _ => null,
            },
          ),
        ),
      ),
      GoRoute(
        path: '/patients/:id/runs/:runId',
        pageBuilder: (context, state) => _shell(
          context,
          state,
          PatientPage(
            backend: widget.backend,
            patientId: state.pathParameters['id']!,
            tab: 'runs',
            runId: state.pathParameters['runId'],
            unsaved: _unsaved,
            onViewed: (id) => _lastViewed = id,
          ),
        ),
      ),
      GoRoute(
        path: '/patients/:id/:tab',
        redirect: (context, state) =>
            patientTabs.containsKey(state.pathParameters['tab'])
            ? null
            : '/patients/${state.pathParameters['id']}/runs',
        pageBuilder: (context, state) => _shell(
          context,
          state,
          PatientPage(
            backend: widget.backend,
            patientId: state.pathParameters['id']!,
            tab: state.pathParameters['tab']!,
            onViewed: (id) => _lastViewed = id,
            unsaved: _unsaved,
            photoSource: widget.photoSource,
          ),
        ),
      ),
    ],
  );

  // One page key for every signed-in route, so the shell stays put while the
  // OT moves between pages: the Patient list loads once per sign-in and
  // search keeps its text. Not a ShellRoute, whose nested Navigator would
  // trap Tab inside the page and out of the sidebar.
  Page<void> _shell(BuildContext context, GoRouterState state, Widget page) =>
      NoTransitionPage(
        key: const ValueKey('shell'),
        child: OtShell(
          backend: widget.backend,
          photoSource: widget.photoSource,
          selectedId: state.pathParameters['id'],
          onOpen: (id) => context.go('/patients/$id/runs'),
          onAddPatient: () => context.go('/patients/new'),
          onSignOut: () => _signOut(context),
          newPatients: _added,
          child: page,
        ),
      );

  @override
  void dispose() {
    _stopGuardingClose();
    _unsaved.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'HANDS for OTs',
    debugShowCheckedModeBanner: false,
    theme: handsTheme,
    builder: handsSkeletonBuilder,
    routerConfig: _router,
  );
}
