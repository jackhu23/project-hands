import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../cloud/cloud_backend.dart';
import '../theme.dart';
import 'sign_in_screen.dart';

/// The OT web app (ADR 0004): URL routes, with every page but Sign in
/// behind the OT's sign-in.
class OtWebApp extends StatefulWidget {
  const OtWebApp({
    super.key,
    required this.backend,
    required this.clinic,
    this.initialLocation = '/',
  });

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

  Future<void> _signOut(BuildContext context) async {
    await widget.backend.signOut();
    if (context.mounted) context.go('/sign-in');
  }

  late final GoRouter _router = GoRouter(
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
        builder: (context, state) => _Landing(
          backend: widget.backend,
          lastViewed: _lastViewed,
          onSignOut: () => _signOut(context),
        ),
      ),
      GoRoute(
        path: '/patients/:id/runs',
        builder: (context, state) => _Placeholder(
          title: _lastViewed = state.pathParameters['id']!,
          onSignOut: () => _signOut(context),
        ),
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'HANDS for OTs',
    debugShowCheckedModeBanner: false,
    theme: handsTheme,
    routerConfig: _router,
  );
}

/// Spec D4: opens the last-viewed Patient, else the first, else shows the
/// no-Patients state.
class _Landing extends StatefulWidget {
  const _Landing({
    required this.backend,
    required this.lastViewed,
    required this.onSignOut,
  });

  final CloudBackend backend;
  final String? lastViewed;
  final VoidCallback onSignOut;

  @override
  State<_Landing> createState() => _LandingState();
}

class _LandingState extends State<_Landing> {
  late final Future<List<String>> _patientIds = _open();

  Future<List<String>> _open() async {
    final ids = [
      for (final row in await widget.backend.patients()) row.profile.patientId,
    ];
    // The last-viewed Patient may belong to another OT, or be gone.
    final id = ids.contains(widget.lastViewed)
        ? widget.lastViewed
        : ids.firstOrNull;
    if (id != null && mounted) context.go('/patients/$id/runs');
    return ids;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _patientIds,
    builder: (context, snapshot) => switch (snapshot) {
      AsyncSnapshot(hasError: true) => _Placeholder(
        title: "Couldn't load your Patients.",
        onSignOut: widget.onSignOut,
      ),
      AsyncSnapshot(data: []) => _Placeholder(
        title: "You don't have any Patients yet.",
        onSignOut: widget.onSignOut,
      ),
      _ => const Scaffold(backgroundColor: HandsColors.webCanvas),
    },
  );
}

// shortcut: a bare page until the app shell and Patient page (#70) replace it.
class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.title, required this.onSignOut});

  final String title;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HandsColors.webCanvas,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: HandsText.webTitle),
          const SizedBox(height: HandsSizes.gap),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, HandsSizes.webMinTouch),
            ),
            onPressed: onSignOut,
            child: Text('Sign out', style: HandsText.webLabel),
          ),
        ],
      ),
    ),
  );
}
