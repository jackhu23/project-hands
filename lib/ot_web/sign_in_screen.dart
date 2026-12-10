import 'package:flutter/material.dart';

import '../cloud/cloud_backend.dart';
import '../theme.dart';
import '../widgets/line_icon.dart';

/// W1: an OT signs in with their email and password. There's no self-service
/// reset and no sign-up; OT accounts are seeded.
class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.backend,
    required this.clinic,
    required this.onSignedIn,
  });

  final CloudBackend backend;

  /// Shown in the footer.
  final String clinic;

  final VoidCallback onSignedIn;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.backend.signIn(_email.text.trim(), _password.text);
      if (mounted) widget.onSignedIn();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = switch (e) {
            // Generic on purpose: never say whether the email exists.
            CloudException(failure: CloudFailure.wrongCredentials) =>
              'Email or password is wrong.',
            CloudException(failure: CloudFailure.offline) =>
              "Can't reach the server. Try again.",
            _ => "Couldn't sign in. Try again.",
          },
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _decoration({Widget? suffix}) => InputDecoration(
    filled: true,
    fillColor: HandsColors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
    suffixIcon: suffix,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(HandsSizes.radiusInput),
      borderSide: const BorderSide(color: HandsColors.borderControl),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(HandsSizes.radiusInput),
      borderSide: const BorderSide(color: HandsColors.tealMid, width: 2),
    ),
  );

  Widget _field(String label, Widget field) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // The field carries the label for screen readers.
      ExcludeSemantics(child: Text(label, style: HandsText.webLabel)),
      const SizedBox(height: 8),
      Semantics(
        label: label,
        child: SizedBox(height: HandsSizes.webInputH, child: field),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: HandsGradients.brand),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                // Fills the page, so the gradient does too.
                constraints: BoxConstraints(
                  minWidth: constraints.maxWidth,
                  minHeight: constraints.maxHeight,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(
                        top: HandsSizes.webLogoTop,
                      ),
                      child: Image.asset(
                        'assets/logos/carle-health-white.png',
                        height: HandsSizes.webLogoH,
                        semanticLabel: 'Carle Health',
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(HandsSizes.gap),
                      child: _card(error),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 40),
                      child: Text(widget.clinic, style: HandsText.webFooter),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(String? error) => Container(
    constraints: const BoxConstraints(maxWidth: HandsSizes.webCardMaxW),
    padding: const EdgeInsets.all(HandsSizes.webCardPad),
    decoration: BoxDecoration(
      color: HandsColors.white,
      borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
      boxShadow: const [
        BoxShadow(
          color: HandsColors.shadowStrong,
          blurRadius: HandsSizes.webCardShadowBlur,
          offset: Offset(0, HandsSizes.webCardShadowDy),
        ),
      ],
    ),
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('HANDS · FOR OTs', style: HandsText.webEyebrow),
          const SizedBox(height: 14),
          Semantics(
            header: true,
            child: Text('Sign in', style: HandsText.webTitle),
          ),
          const SizedBox(height: 22),
          _field(
            'Email',
            TextField(
              controller: _email,
              style: HandsText.webInput,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              decoration: _decoration(),
            ),
          ),
          const SizedBox(height: 20),
          _field(
            'Password',
            TextField(
              controller: _password,
              style: HandsText.webInput,
              obscureText: !_showPassword,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _signIn(),
              decoration: _decoration(
                suffix: IconButton(
                  tooltip: _showPassword ? 'Hide password' : 'Show password',
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                  icon: lineIcon(
                    _showPassword ? eyeOffIcon : eyeIcon,
                    HandsColors.inkMuted,
                    22,
                  ),
                ),
              ),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: HandsColors.pinkPill,
                  borderRadius: BorderRadius.circular(HandsSizes.radiusInput),
                ),
                child: Text(error, style: HandsText.webError),
              ),
            ),
          ],
          const SizedBox(height: 24),
          _signInButton(),
          const SizedBox(height: 20),
          Text(
            'Forgot password? Ask your administrator.',
            style: HandsText.webHint,
          ),
        ],
      ),
    ),
  );

  Widget _signInButton() => Semantics(
    button: true,
    enabled: !_busy,
    child: Material(
      color: Colors.transparent,
      child: Ink(
        height: HandsSizes.webButtonH,
        decoration: BoxDecoration(
          gradient: HandsGradients.brandButton,
          borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(HandsSizes.radiusCard),
          onTap: _busy ? null : _signIn,
          child: Center(
            child: _busy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      color: HandsColors.white,
                      strokeWidth: 2.5,
                      semanticsLabel: 'Signing in',
                    ),
                  )
                : Text('Sign in', style: HandsText.webButton),
          ),
        ),
      ),
    ),
  );
}
