import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_colours.dart';
import '../admin/admin_navigation_screen.dart';
import '../main_navigation_screen.dart';
import 'email_verification_screen.dart';
import 'reset_password_screen.dart';
import 'splash_screen.dart';

// Real UserTypeID values from tblUserType.
const String adminUserTypeId = '2d8f2149-ebc6-4f37-8779-fa989d3b71f9';
const String customerUserTypeId = '353c1319-11ce-4926-b488-586e04c73cce';

enum _GateDestination { admin, customer, verifyEmail, blocked }

class _GateResult {
  const _GateResult(this.destination, [this.message = '']);
  final _GateDestination destination;
  final String message;
}

/// Single source of truth for who gets into the app.
///
/// A signed-in session on its own is NOT enough:
/// - the email must be verified, and
/// - tblUser must contain a row for this user with a known
///   Admin or Customer role.
///
/// If the role query fails, the row is missing, or the role is
/// anything else, the user lands on an "access not set up"
/// screen with Retry and Log out. There is deliberately no
/// silent fallback to the customer (or admin) side.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Future<_GateResult>? _future;
  String? _futureUserId;
  int _retryCount = 0;

  Future<_GateResult> _resolve(User user) async {
    if (user.emailConfirmedAt == null) {
      return const _GateResult(_GateDestination.verifyEmail);
    }
    try {
      final row = await Supabase.instance.client
          .from('tblUser')
          .select('UserTypeID')
          .eq('UserID', user.id)
          .maybeSingle();
      if (row == null) {
        return const _GateResult(
          _GateDestination.blocked,
          'Your account exists, but April Farm has not set up '
          'your access yet. Please contact Sharon, then tap Retry.',
        );
      }
      final roleId = row['UserTypeID']?.toString();
      if (roleId == adminUserTypeId) {
        return const _GateResult(_GateDestination.admin);
      }
      if (roleId == customerUserTypeId) {
        return const _GateResult(_GateDestination.customer);
      }
      return const _GateResult(
        _GateDestination.blocked,
        'Your account role is not set up for app access yet. '
        'Please contact Sharon, then tap Retry.',
      );
    } catch (e) {
      debugPrint('Could not verify user role: $e');
      return const _GateResult(
        _GateDestination.blocked,
        'We could not check your account just now. '
        'Check your connection, then tap Retry.',
      );
    }
  }

  void _retry() {
    setState(() {
      _retryCount++;
      _future = null;
      _futureUserId = null;
    });
  }

  Future<void> _logOut() async {
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    setState(() {
      _future = null;
      _futureUserId = null;
    });
  }

  Widget _blockedScreen(String message) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.peachTint,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.orangeSoft.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Icon(
                      Icons.lock_outline,
                      size: 40,
                      color: AppColors.orangeSoft,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Access not set up yet',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.fraunces(
                      color: AppColors.cream,
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: _retry,
                      child: const Text(
                        'Retry',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _logOut,
                    child: const Text(
                      'Log out',
                      style: TextStyle(
                        color: AppColors.orangeSoft,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        // A password-reset link signs the user in with a recovery
        // session. Send them to the reset screen instead of home.
        if (snapshot.data?.event == AuthChangeEvent.passwordRecovery) {
          return const ResetPasswordScreen();
        }

        final session =
            snapshot.data?.session ??
            Supabase.instance.client.auth.currentSession;
        if (session == null) {
          _future = null;
          _futureUserId = null;
          return const SplashScreen();
        }

        // Cache the future per user so rebuilds do not re-query
        // the role (and flash the loading spinner) every frame.
        if (_future == null || _futureUserId != session.user.id) {
          _futureUserId = session.user.id;
          _future = _resolve(session.user);
        }

        return FutureBuilder<_GateResult>(
          key: ValueKey('gate-$_retryCount-${session.user.id}'),
          future: _future,
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                backgroundColor: AppColors.background,
                body: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.orangeSoft,
                  ),
                ),
              );
            }
            final result = roleSnapshot.data;
            if (result == null) {
              return _blockedScreen(
                'We could not check your account just now. '
                'Check your connection, then tap Retry.',
              );
            }
            switch (result.destination) {
              case _GateDestination.admin:
                return const AdminNavigationScreen();
              case _GateDestination.customer:
                return const MainNavigationScreen();
              case _GateDestination.verifyEmail:
                return EmailVerificationScreen(email: session.user.email);
              case _GateDestination.blocked:
                return _blockedScreen(result.message);
            }
          },
        );
      },
    );
  }
}
