import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../data/google_auth.dart';

class SignInPage extends StatefulWidget {
  final Future<void> Function() signIn;

  const SignInPage({super.key, this.signIn = signInWithGoogle});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  bool _busy = false;

  void _showFailure(String reason) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sign-in failed: $reason')),
    );
  }

  Future<void> _signIn() async {
    setState(() => _busy = true);
    try {
      await widget.signIn();
    } on GoogleSignInException catch (e) {
      // Closing the account picker is not a failure.
      if (e.code != GoogleSignInExceptionCode.canceled) {
        _showFailure(e.description ?? e.code.name);
      }
    } on FirebaseAuthException catch (e) {
      _showFailure(e.message ?? e.code);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final form = _SignInForm(busy: _busy, onSignIn: _signIn);
    return Scaffold(
      // The form side sits on the primary: deep in light mode, a light
      // tint in dark mode, so it follows the theme.
      backgroundColor: scheme.primary,
      body: LayoutBuilder(
        builder: (context, box) {
          // Wide screens (the web dashboard) split into a brand panel and
          // the form; phones keep one centered column.
          if (box.maxWidth >= 840) {
            return Row(
              children: [
                const Expanded(child: _BrandPanel()),
                Expanded(child: Center(child: form)),
              ],
            );
          }
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _CapTile(size: 88),
                  const SizedBox(height: 24),
                  form,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The brand's darkish fill: the raw teal swatch (the signed-out accent)
/// sunk toward black. Built from the swatch, not the scheme, so it stays the
/// same dark in light and dark mode.
LinearGradient _darkBrand([Color accent = const Color(0xFF009688)]) =>
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(accent, Colors.black, 0.55)!,
        Color.lerp(accent, Colors.black, 0.8)!,
      ],
    );

/// The grad-cap glyph on the brand's dark gradient, the same art as the launcher
/// icon.
class _CapTile extends StatelessWidget {
  final double size;

  const _CapTile({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: _darkBrand(),
      ),
      child: Image.asset('assets/icons/png/grad_cap.png', fit: BoxFit.contain),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const ink = Colors.white;
    return Container(
      decoration: BoxDecoration(gradient: _darkBrand()),
      padding: const EdgeInsets.all(56),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset('assets/icons/png/grad_cap.png', width: 96, height: 96),
          const SizedBox(height: 32),
          Text(
            'Your week of classes,\nalways one glance away.',
            style: text.displaySmall?.copyWith(
              color: ink,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'The same routine as your phone, on any screen.',
            style: text.titleMedium?.copyWith(color: ink.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }
}

class _SignInForm extends StatelessWidget {
  final bool busy;
  final VoidCallback onSignIn;

  const _SignInForm({required this.busy, required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Card(
        elevation: 0,
        color: scheme.surface,
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'ClasSync',
                style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Sign in to see your routine, class tests and exams.',
                style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              for (final (icon, line) in const [
                (Icons.schedule, 'What is on now, and what comes next'),
                (Icons.assignment_outlined, 'Class tests, assignments and exams'),
                (Icons.sync, 'Synced with the ClasSync phone app'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Icon(icon, size: 20, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(child: Text(line, style: text.bodyMedium)),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: busy ? null : onSignIn,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                icon: busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login),
                label: const Text('Sign in with Google'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
